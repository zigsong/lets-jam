import 'package:flutter/material.dart';
import 'package:lets_jam/models/concert_post.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';
import 'package:lets_jam/widgets/custom_form.dart';
import 'package:lets_jam/widgets/text_input.dart';
import 'package:lets_jam/widgets/wide_button.dart';

class ConcertComposeScreen extends StatefulWidget {
  const ConcertComposeScreen({super.key});

  @override
  State<ConcertComposeScreen> createState() => _ConcertComposeScreenState();
}

class _ConcertComposeScreenState extends State<ConcertComposeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _contact = TextEditingController();
  final _role = TextEditingController();
  ConcertPostType _type = ConcertPostType.promotion;
  DateTime? _date;

  bool get _isRecruitment => _type == ConcertPostType.recruitment;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _contact.dispose();
    _role.dispose();
    super.dispose();
  }

  void _submit() {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();
    Navigator.of(context).pop(ConcertPost(
      type: _type,
      title: _title.text.trim(),
      description: _description.text.trim(),
      location: _location.text.trim(),
      contact: _contact.text.trim(),
      role: _isRecruitment ? _role.text.trim() : null,
      date: _date,
    ));
  }

  Future<void> _pickDate(FormFieldState<DateTime> field) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: field.value?.isBefore(today) == false ? field.value : today,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
      helpText: '공연 날짜 선택',
      cancelText: '취소',
      confirmText: '확인',
      fieldLabelText: '공연 날짜',
    );
    if (date != null && field.mounted) field.didChange(date);
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String requiredMessage,
    String? subtitle,
    bool multiline = false,
    int? maxLength,
  }) {
    final input = TextInput(
      controller: controller,
      label: subtitle == null ? label : null,
      isRequired: true,
      maxLength: maxLength,
      keyboardType: multiline ? TextInputType.multiline : null,
      minLines: multiline ? 3 : null,
      validator: (value) =>
          (value?.trim().isEmpty ?? true) ? requiredMessage : null,
    );
    if (subtitle == null) return input;

    return CustomForm(
      label: label,
      isRequired: true,
      subTitle: subtitle,
      content: input,
    );
  }

  Widget _typeOption(ConcertPostType type) {
    final selected = _type == type;
    final color = selected
        ? ColorSeed.boldOrangeStrong.color
        : ColorSeed.meticulousGrayMedium.color;

    return Expanded(
      child: Semantics(
        selected: selected,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            backgroundColor: selected ? ColorSeed.boldOrangeLight.color : null,
            side: BorderSide(color: color),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          onPressed: () => setState(() => _type = type),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  type.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 4),
              CircleAvatar(
                radius: 12,
                backgroundColor: color,
                child: Image.asset(
                  'assets/icons/check.png',
                  width: 11.5,
                  excludeFromSemantics: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateField() {
    return CustomForm(
      label: _isRecruitment ? '공연 날짜 (선택)' : '공연 날짜',
      isRequired: !_isRecruitment,
      content: FormField<DateTime>(
        onSaved: (value) => _date = value,
        validator: (value) =>
            value == null && !_isRecruitment ? '공연 날짜를 선택해 주세요' : null,
        builder: (field) {
          final date = field.value;
          final border = OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: ColorSeed.meticulousGrayLight.color),
          );
          return InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => _pickDate(field),
            child: InputDecorator(
              decoration: InputDecoration(
                border: border,
                enabledBorder: border,
                errorText: field.errorText,
                suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              child: Text(
                date == null ? '날짜를 선택해 주세요' : formatConcertDate(date),
                style: TextStyle(
                  fontSize: 13,
                  color: date == null
                      ? ColorSeed.organizedBlackLight.color
                      : ColorSeed.organizedBlackMedium.color,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = ColorSeed.boldOrangeStrong.color;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '글쓰기',
          style: TextStyle(
            fontSize: 16,
            color: accent,
            fontWeight: FontWeight.w500,
          ),
        ),
        forceMaterialTransparency: true,
        backgroundColor: ColorSeed.boldOrangeLight.color,
        elevation: 0,
        iconTheme: IconThemeData(color: accent, size: 20),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CustomForm(
                  label: '어떤 글인가요?',
                  isRequired: true,
                  content: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _typeOption(ConcertPostType.promotion),
                        const SizedBox(width: 8),
                        _typeOption(ConcertPostType.recruitment),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                _textField(
                  controller: _title,
                  label: '제목',
                  maxLength: 30,
                  requiredMessage: '제목을 입력해 주세요',
                ),
                const SizedBox(height: 30),
                _textField(
                  controller: _location,
                  label: '공연 장소',
                  requiredMessage: '공연 장소를 입력해 주세요',
                ),
                const SizedBox(height: 30),
                _dateField(),
                if (_isRecruitment) ...[
                  const SizedBox(height: 30),
                  _textField(
                    controller: _role,
                    label: '모집 세션',
                    requiredMessage: '모집 세션을 입력해 주세요',
                  ),
                ],
                const SizedBox(height: 30),
                _textField(
                  controller: _contact,
                  label: '연락처',
                  subtitle: '카카오톡 오픈채팅방 링크, SNS 계정 등 공개 가능한 연락처를 적어주세요',
                  requiredMessage: '연락처를 입력해 주세요',
                ),
                const SizedBox(height: 30),
                _textField(
                  controller: _description,
                  label: '자세한 글',
                  multiline: true,
                  requiredMessage: '상세 내용을 입력해 주세요',
                ),
                const SizedBox(height: 30),
                WideButton(text: '게시하기', onPressed: _submit),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
