import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lets_jam/screens/upload_screen/hashtag_selector.dart';
import 'package:lets_jam/screens/upload_screen/region_selector.dart';
import 'package:lets_jam/screens/upload_screen/upload_type_toggler.dart';
import 'package:lets_jam/utils/analytics.dart';
import 'package:lets_jam/utils/app_dialog.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
import 'package:lets_jam/utils/custom_snackbar.dart';
import 'package:lets_jam/utils/image_upload.dart';
import 'package:lets_jam/widgets/confirm_dialog.dart';
import 'package:lets_jam/widgets/custom_form.dart';
import 'package:lets_jam/widgets/multiple_image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lets_jam/controllers/session_controller.dart';
import 'package:lets_jam/models/post_model.dart';
import 'package:lets_jam/models/find_session_upload_model.dart';
import 'package:lets_jam/widgets/text_input.dart';
import 'package:lets_jam/widgets/wide_button.dart';
import 'package:lets_jam/widgets/session_selector.dart';
import 'package:lets_jam/widgets/form_error_message.dart';

enum PostFormMode { create, edit }

/// 글 작성 완료 후 방금 만든 글의 상세 화면으로 이동하기 위해 반환하는 결과
typedef CreatedPostResult = ({
  String postId,
  String userId,
  PostTypeEnum postType,
});

class PostFormScreen extends StatefulWidget {
  final PostFormMode mode;
  final PostModel? post;
  final PostTypeEnum? initialPostType;

  const PostFormScreen({
    super.key,
    required this.mode,
    this.post,
    this.initialPostType,
  });

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final FocusNode _titleFocus = FocusNode();
  final FocusNode _contactFocus = FocusNode();

  final supabase = Supabase.instance.client;
  final SessionController sessionController = Get.find<SessionController>();

  late FindSessionUploadModel formData;
  PostTypeEnum postType = PostTypeEnum.findBand;

  // validation용
  String? _titleErrorText;
  String? _contactErrorText;
  bool _sessionError = false;
  String? _regionErrorText;
  bool _hashtagError = false;
  bool _isSubmitting = false;

  final _sessionKey = GlobalKey();

  bool get _isSubmitDisabled =>
      formData.title.trim().isEmpty ||
      formData.title.characters.length > 30 ||
      formData.sessions.isEmpty ||
      formData.contact.trim().isEmpty ||
      formData.regions.isEmpty;

  /// 뒤로가기 시점에 작성 내용이 바뀌었는지 비교하기 위한 초기 스냅샷.
  /// create 모드면 빈 폼, edit 모드면 원본 글의 서명이 된다.
  late final String _initialSignature;

  /// 폼 내용을 문자열로 직렬화해 변경 여부 비교에 사용한다.
  String _signatureOf(FindSessionUploadModel d) => [
        d.title,
        d.sessions.map((e) => e.name).join(','),
        d.regions.map((e) => e.name).join(','),
        d.contact,
        d.description,
        d.tags.join(','),
        d.images.join(','),
      ].join('|');

  /// 초기 상태와 비교해 작성 중인 내용이 있는지 여부.
  bool get _isDirty => _signatureOf(formData) != _initialSignature;

  @override
  void initState() {
    super.initState();

    if (widget.mode == PostFormMode.edit && widget.post != null) {
      postType = widget.post!.postType;
      formData = FindSessionUploadModel.fromPost(widget.post!);
    } else {
      postType = widget.initialPostType ?? PostTypeEnum.findMember;
      formData = FindSessionUploadModel.init();
    }

    _initialSignature = _signatureOf(formData);
  }

  /// 뒤로가기 시 작성 중인 내용이 있으면 확인 알럿을 띄운다.
  /// '나가기'면 화면을 닫고, '계속 작성하기'면 알럿만 닫는다.
  void _confirmLeave() {
    FocusScope.of(context).unfocus();
    showAppDialog(
      context: context,
      builder: (dialogContext) => ConfirmDialog(
        title: '작성 중인 글이 있어요',
        message: '지금까지 작성한 내용은 저장되지 않아요',
        leftText: '나가기',
        rightText: '계속 작성하기',
        onLeft: () {
          Navigator.of(dialogContext).pop();
          Navigator.of(context).pop();
        },
        onRight: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  void _selectUploadType(PostTypeEnum type) {
    setState(() {
      postType = type;

      if (type == PostTypeEnum.findBand) {
        formData.sessions.clear();
      }
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    setState(() {
      _titleErrorText = null;
      _contactErrorText = null;
      _sessionError = false;
      _regionErrorText = null;
      _hashtagError = false;
    });

    bool hasError = false;

    if (formData.title.trim().isEmpty) {
      _titleErrorText = '제목을 입력해주세요';
      hasError = true;
    } else if (formData.title.characters.length > 30) {
      _titleErrorText = '제목은 30자까지 입력할 수 있어요';
      hasError = true;
    }
    if (formData.sessions.isEmpty) {
      _sessionError = true;
      hasError = true;
    }
    if (formData.regions.isEmpty) {
      _regionErrorText = '지역을 선택해주세요';
      hasError = true;
    }
    if (formData.contact.trim().isEmpty) {
      _contactErrorText = '연락처를 입력해주세요';
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      if (formData.title.isEmpty) {
        FocusScope.of(context).requestFocus(_titleFocus);
      } else if (formData.sessions.isEmpty &&
          _sessionKey.currentContext != null) {
        Scrollable.ensureVisible(_sessionKey.currentContext!,
            duration: const Duration(milliseconds: 300));
      } else if (formData.contact.isEmpty) {
        FocusScope.of(context).requestFocus(_contactFocus);
      }
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final Object popResult;
    try {
      if (widget.mode == PostFormMode.create) {
        popResult = await _insertPost();
      } else {
        await _updatePost();
        popResult = true;
      }
    } catch (e) {
      debugPrint('저장 에러: $e');
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(customSnackbar('저장 실패: $e'));
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      customSnackbar(
          widget.mode == PostFormMode.create ? '게시글을 작성했습니다.' : '게시글을 수정했습니다.'),
    );
    Navigator.pop(context, popResult);
  }

  Map<String, dynamic> _postFields(String userId) => {
        'user_id': userId,
        'title': formData.title,
        'sessions': formData.sessions.map((e) => e.name).toList(),
        'regions': formData.regions.map((e) => e.displayName).toList(),
        'contact': formData.contact,
        'description': formData.description,
        'tags': List.of(formData.tags),
      };

  Future<CreatedPostResult> _insertPost() async {
    final user = sessionController.user.value;
    final userId = user!.id;
    final submittedPostType = postType;
    final fields = _postFields(userId);

    final imageUrls = await uploadImages(List.of(formData.images),
        pathPrefix: 'post_uploads');

    final inserted = await supabase
        .from('posts')
        .insert({
          ...fields,
          'images': imageUrls,
          'post_type': submittedPostType.name,
        })
        .select('id')
        .single();

    unawaited(
        Future<void>.sync(() => Analytics.writePost(submittedPostType.name))
            .catchError((Object e) {
      debugPrint('게시글 작성 이벤트 기록 에러: $e');
    }));

    return (
      postId: inserted['id'] as String,
      userId: userId,
      postType: submittedPostType,
    );
  }

  Future<void> _updatePost() async {
    final user = sessionController.user.value;
    final userId = user!.id;
    final fields = _postFields(userId);

    final prevImages = widget.post!.images ?? [];
    final imageUrls = <String>[];

    for (final img in List.of(formData.images)) {
      if (prevImages.contains(img)) {
        imageUrls.add(img);
      } else {
        final uploaded = await uploadImages([img], pathPrefix: 'post_uploads');
        imageUrls.addAll(uploaded);
      }
    }

    await supabase.from('posts').update({
      ...fields,
      'images': imageUrls,
    }).eq('id', widget.post!.id);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop || _isSubmitting) return;
        if (_isDirty) {
          _confirmLeave();
        } else {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.mode == PostFormMode.create ? '글쓰기' : '수정하기',
            style: TextStyle(
                fontSize: 16,
                color: ColorSeed.boldOrangeStrong.color,
                fontWeight: FontWeight.w500),
          ),
          forceMaterialTransparency: true,
          backgroundColor: ColorSeed.boldOrangeLight.color,
          elevation: 0,
          iconTheme:
              IconThemeData(color: ColorSeed.boldOrangeStrong.color, size: 20),
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
            child: Column(
              children: [
                if (widget.mode == PostFormMode.create)
                  Column(
                    children: [
                      UploadTypeToggler(
                        onSelect: _selectUploadType,
                        selectedType: postType,
                      ),
                      const SizedBox(
                        height: 30,
                      ),
                    ],
                  ),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextInput(
                        label: '제목',
                        focusNode: _titleFocus,
                        initialValue: formData.title,
                        isRequired: true,
                        errorText: _titleErrorText,
                        onChanged: (value) {
                          setState(() {
                            formData.title = value;
                            _titleErrorText = value.characters.length > 30
                                ? '제목은 30자까지 입력할 수 있어요'
                                : null;
                          });
                        },
                      ),
                      const SizedBox(
                        height: 30,
                      ),
                      CustomForm(
                        key: _sessionKey,
                        label: '세션',
                        subTitle: postType == PostTypeEnum.findBand
                            ? '밴드에서 하고 싶은 세션을 선택해주세요 (최대 2개)'
                            : '밴드가 원하는 멤버의 세션을 모두 선택해주세요.',
                        isRequired: true,
                        content: SessionSelector(
                          selectedSessions: formData.sessions,
                          onChange: (session) {
                            setState(() {
                              if (formData.sessions.contains(session)) {
                                formData.sessions.remove(session);
                              } else {
                                if (postType == PostTypeEnum.findBand &&
                                    formData.sessions.length >= 2) {
                                  return;
                                }
                                formData.sessions.add(session);
                              }
                              _sessionError = false;
                            });
                          },
                        ),
                      ),
                      if (_sessionError)
                        const FormErrorMessage(message: '1개 이상 선택해주세요'),
                      const SizedBox(
                        height: 30,
                      ),
                      CustomForm(
                        label: '지역',
                        isRequired: true,
                        subTitle: '합주할 수 있는 지역을 선택해 주세요 (최대 3개)',
                        content: RegionSelector(
                          selectedRegions: formData.regions,
                          onChange: (region) {
                            setState(() {
                              if (formData.regions.contains(region)) {
                                formData.regions.remove(region);
                              } else {
                                if (formData.regions.length >= 3) {
                                  _regionErrorText = '3개까지 선택할 수 있어요';
                                  return;
                                }
                                _regionErrorText = null;
                                formData.regions.add(region);
                              }
                            });
                          },
                        ),
                      ),
                      if (_regionErrorText != null)
                        FormErrorMessage(message: _regionErrorText!),
                      const SizedBox(
                        height: 30,
                      ),
                      CustomForm(
                        label: '해시태그',
                        subTitle: '자유롭게 작성해주세요 (최대 5개) 예) #대학생밴드 #데이식스 #메탈',
                        content: HashTagSelector(
                          selectedTags: formData.tags,
                          onSelect: (tag) {
                            setState(() {
                              if (formData.tags.contains(tag)) {
                                formData.tags.remove(tag);
                                _hashtagError = false;
                              } else {
                                if (formData.tags.length >= 5) {
                                  _hashtagError = true;
                                  return;
                                }
                                _hashtagError = false;
                                formData.tags.add(tag);
                              }
                            });
                          },
                        ),
                      ),
                      if (_hashtagError)
                        const FormErrorMessage(message: '5개까지 입력할 수 있어요'),
                      const SizedBox(
                        height: 30,
                      ),
                      CustomForm(
                        label: '사진',
                        subTitle: '나를 소개할 수 있는 사진을 올려주세요 (최대 5장)',
                        content: MultipleImagePicker(
                            onSelect: (file) {
                              setState(() {
                                if (formData.images.contains(file.path)) {
                                  formData.images.remove(file.path);
                                } else {
                                  formData.images.add(file.path);
                                }
                              });
                            },
                            images: formData.images),
                      ),
                      const SizedBox(
                        height: 30,
                      ),
                      CustomForm(
                        label: '연락처',
                        isRequired: true,
                        subTitle: '카카오톡 오픈채팅방 링크, SNS 계정 등 공개 가능한 연락처를 적어주세요',
                        content: TextInput(
                          focusNode: _contactFocus,
                          initialValue: formData.contact,
                          errorText: _contactErrorText,
                          onChanged: (value) {
                            setState(() {
                              formData.contact = value;
                              _contactErrorText = null;
                            });
                          },
                        ),
                      ),
                      const SizedBox(
                        height: 30,
                      ),
                      CustomForm(
                        label: '자세한 글',
                        subTitle: '함께 하고 싶은 음악 스타일, 연습 일정 등을 적어 주세요',
                        content: TextInput(
                          initialValue: formData.description,
                          onChanged: (value) {
                            formData.description = value;
                          },
                          keyboardType: TextInputType.multiline,
                          minLines: 3,
                        ),
                      ),
                      const SizedBox(
                        height: 30,
                      ),
                      WideButton(
                        text: widget.mode == PostFormMode.create
                            ? '게시하기'
                            : '수정하기',
                        onPressed: _submit,
                        disabled: _isSubmitDisabled,
                        isLoading: _isSubmitting,
                      ),
                      const SizedBox(
                        height: 20,
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
