import 'package:flutter/material.dart';

class CancelReasonWidget extends StatefulWidget {
	final ValueChanged<String?> onChanged;
	final String? initialReason;
	const CancelReasonWidget({super.key, required this.onChanged, this.initialReason});

	@override
	State<CancelReasonWidget> createState() => _CancelReasonWidgetState();
}

class _CancelReasonWidgetState extends State<CancelReasonWidget> {
	final TextEditingController _customCtrl = TextEditingController();
	String? _selected;

	final _reasons = const <String>[
		'Thay đổi kế hoạch',
		'Đặt nhầm thông tin',
		'Tìm được lựa chọn khác',
		'Lý do khác',
	];

	@override
	void initState() {
		super.initState();
		_selected = widget.initialReason;
		if (_selected != null && !_reasons.contains(_selected!)) {
			_customCtrl.text = _selected!;
		}
	}

	@override
	void dispose() {
		_customCtrl.dispose();
		super.dispose();
	}

	void _onSelect(String v) {
		setState(() {
			_selected = v;
			if (v != 'Lý do khác') {
				_customCtrl.clear();
				widget.onChanged(v);
			} else {
				// keep waiting for custom input
				widget.onChanged(_customCtrl.text.trim().isNotEmpty ? _customCtrl.text.trim() : null);
			}
		});
	}

	@override
	Widget build(BuildContext context) {
		final theme = Theme.of(context);
		final isOther = _selected == 'Lý do khác';
		return Column(
			crossAxisAlignment: CrossAxisAlignment.start,
			children: [
				Text('Lý do hủy', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
				const SizedBox(height: 8),
				..._reasons.map((r) => RadioListTile<String>(
							contentPadding: EdgeInsets.zero,
							dense: true,
							value: r,
							groupValue: _selected,
							onChanged: (v) => _onSelect(v!),
							title: Text(r),
						)),
				if (isOther)
					Padding(
						padding: const EdgeInsets.only(top: 8),
						child: TextField(
							controller: _customCtrl,
							maxLines: 3,
							decoration: const InputDecoration(
								labelText: 'Nhập lý do',
								alignLabelWithHint: true,
								border: OutlineInputBorder(),
							),
							onChanged: (v) => widget.onChanged(v.trim().isNotEmpty ? v.trim() : null),
						),
					),
			],
		);
	}
}

