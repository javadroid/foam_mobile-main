import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:foam_mobile/utils/values.dart';

/// A responsive quantity selector supporting:
/// - Single tap on `Add` / `−` / `+`
/// - Long-press accelerating repeat on `−` / `+`
/// - Horizontal drag/swipe across `Add` or the pill to rapidly scrub quantity
/// - Tap on the quantity number to open a precision slider + scroll wheel sheet
/// - Optional expandable inline [QuantitySliderBar] beneath the selector
class SliderQuantitySelector extends StatefulWidget {
  final int quantity;
  final ValueChanged<int> onChanged;
  final int maxQuantity;
  final int sliderMax;
  final int? unitPrice;
  final bool showInlineSlider;
  final String? itemName;

  const SliderQuantitySelector({
    super.key,
    required this.quantity,
    required this.onChanged,
    this.maxQuantity = 99,
    this.sliderMax = 20,
    this.unitPrice,
    this.showInlineSlider = true,
    this.itemName,
  });

  @override
  State<SliderQuantitySelector> createState() => _SliderQuantitySelectorState();
}

class _SliderQuantitySelectorState extends State<SliderQuantitySelector> {
  static const double _pixelsPerStep = 18.0;

  Timer? _repeatTimer;
  int _repeatTicks = 0;
  int _currentQty = 0;

  int _dragStartQty = 0;
  double _dragAccumulatedDx = 0;
  int _lastTickQty = 0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _currentQty = widget.quantity;
  }

  @override
  void didUpdateWidget(covariant SliderQuantitySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quantity != widget.quantity) {
      _currentQty = widget.quantity;
    }
  }

  @override
  void dispose() {
    _stopRepeat();
    super.dispose();
  }

  void _emitQuantity(int nextQty, {bool haptic = true}) {
    final clamped = nextQty.clamp(0, widget.maxQuantity);
    if (clamped == _currentQty) return;
    _currentQty = clamped;
    if (haptic) {
      HapticFeedback.selectionClick();
    }
    widget.onChanged(clamped);
  }

  void _startRepeat(int delta) {
    _stopRepeat();
    _repeatTicks = 0;
    _scheduleNextRepeat(delta);
  }

  void _scheduleNextRepeat(int delta) {
    final delayMs = _repeatTicks >= 5 ? 65 : 120;
    _repeatTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      final next = _currentQty + delta;
      if (next < 0 || next > widget.maxQuantity) {
        _stopRepeat();
        return;
      }
      _repeatTicks++;
      _emitQuantity(next);
      _scheduleNextRepeat(delta);
    });
  }

  void _stopRepeat() {
    _repeatTimer?.cancel();
    _repeatTimer = null;
    _repeatTicks = 0;
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    _stopRepeat();
    _dragStartQty = _currentQty;
    _dragAccumulatedDx = 0;
    _lastTickQty = _currentQty;
    setState(() => _isDragging = true);
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    _dragAccumulatedDx += details.delta.dx;
    final stepDelta = (_dragAccumulatedDx / _pixelsPerStep).round();
    final nextQty = (_dragStartQty + stepDelta).clamp(0, widget.maxQuantity);
    if (nextQty != _lastTickQty) {
      _lastTickQty = nextQty;
      _emitQuantity(nextQty);
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (mounted) {
      setState(() => _isDragging = false);
    }
  }

  void _onHorizontalDragCancel() {
    if (mounted) {
      setState(() => _isDragging = false);
    }
  }

  Future<void> _openPrecisionPicker() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _QuantityPickerSheet(
        initialQuantity: widget.quantity,
        maxQuantity: widget.maxQuantity,
        unitPrice: widget.unitPrice,
        itemName: widget.itemName,
      ),
    );
    if (picked != null && mounted) {
      _emitQuantity(picked);
    }
  }

  Widget _buildControl() {
    if (widget.quantity <= 0) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _emitQuantity(1),
        onHorizontalDragStart: _onHorizontalDragStart,
        onHorizontalDragUpdate: _onHorizontalDragUpdate,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        onHorizontalDragCancel: _onHorizontalDragCancel,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: AppColors.primaryGradient,
            ),
            borderRadius: FoamRadius.allMd,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Add',
                style: FoamText.labelMd(color: AppColors.onPrimary),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 15,
                color: AppColors.onPrimary.withValues(alpha: 0.85),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: _onHorizontalDragStart,
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      onHorizontalDragCancel: _onHorizontalDragCancel,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: _isDragging
              ? AppColors.primary.withValues(alpha: 0.14)
              : AppColors.primaryTint.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: _isDragging
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.25),
            width: _isDragging ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStepIconButton(
              icon: Icons.remove_rounded,
              filled: false,
              onTap: () => _emitQuantity(_currentQty - 1),
              onLongPressStart: (_) => _startRepeat(-1),
              onLongPressEnd: (_) => _stopRepeat(),
              onLongPressCancel: _stopRepeat,
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _openPrecisionPicker,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 22),
                      child: Text(
                        '${widget.quantity}',
                        textAlign: TextAlign.center,
                        style: FoamText.titleMd(
                          color: AppColors.primary,
                        ).copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    // Subtle drag grip hint
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        3,
                        (_) => Container(
                          width: 3,
                          height: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildStepIconButton(
              icon: Icons.add_rounded,
              filled: true,
              onTap: () => _emitQuantity(_currentQty + 1),
              onLongPressStart: (_) => _startRepeat(1),
              onLongPressEnd: (_) => _stopRepeat(),
              onLongPressCancel: _stopRepeat,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIconButton({
    required IconData icon,
    required bool filled,
    required VoidCallback onTap,
    required GestureLongPressStartCallback onLongPressStart,
    required GestureLongPressEndCallback onLongPressEnd,
    required VoidCallback onLongPressCancel,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPressStart: onLongPressStart,
      onLongPressEnd: onLongPressEnd,
      onLongPressCancel: onLongPressCancel,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.surfaceContainerLowest,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 17,
          color: filled ? AppColors.onPrimary : AppColors.primary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.showInlineSlider) {
      return _buildControl();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _buildControl(),
        QuantitySliderBar(
          quantity: widget.quantity,
          onChanged: widget.onChanged,
          maxQuantity: widget.maxQuantity,
          sliderMax: widget.sliderMax,
          unitPrice: widget.unitPrice,
        ),
      ],
    );
  }
}

/// Full-width expandable inline slider strip that sits cleanly beneath an item
/// row once [quantity] > 0. Auto-expands its upper bound as quantity grows.
class QuantitySliderBar extends StatelessWidget {
  final int quantity;
  final ValueChanged<int> onChanged;
  final int maxQuantity;
  final int sliderMax;
  final int? unitPrice;

  const QuantitySliderBar({
    super.key,
    required this.quantity,
    required this.onChanged,
    this.maxQuantity = 99,
    this.sliderMax = 20,
    this.unitPrice,
  });

  int get _effectiveMax {
    if (quantity < sliderMax) {
      return sliderMax.clamp(1, maxQuantity);
    }
    final expanded = ((quantity + 10) / 10).ceil() * 10;
    return expanded.clamp(1, maxQuantity);
  }

  @override
  Widget build(BuildContext context) {
    final effectiveMax = _effectiveMax;
    final sliderValue = quantity.clamp(0, effectiveMax).toDouble();

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: quantity <= 0
          ? const SizedBox(width: double.infinity, height: 0)
          : Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              decoration: BoxDecoration(
                color: AppColors.primaryTint.withValues(alpha: 0.35),
                borderRadius: FoamRadius.allMd,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Slide to adjust ($quantity)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FoamText.labelMd(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (unitPrice != null)
                        Text(
                          '₦${Constants().currencyFormat(unitPrice! * quantity)}',
                          style: FoamText.labelMd(
                            color: AppColors.primary,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      activeTrackColor: AppColors.primary,
                      inactiveTrackColor:
                          AppColors.primary.withValues(alpha: 0.18),
                      thumbColor: AppColors.primary,
                      overlayColor: AppColors.primary.withValues(alpha: 0.12),
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 8),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 16),
                    ),
                    child: Slider(
                      value: sliderValue,
                      min: 0,
                      max: effectiveMax.toDouble(),
                      divisions: effectiveMax,
                      onChanged: (val) {
                        final next = val.round();
                        if (next != quantity) {
                          HapticFeedback.selectionClick();
                          onChanged(next);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _QuantityPickerSheet extends StatefulWidget {
  final int initialQuantity;
  final int maxQuantity;
  final int? unitPrice;
  final String? itemName;

  const _QuantityPickerSheet({
    required this.initialQuantity,
    required this.maxQuantity,
    this.unitPrice,
    this.itemName,
  });

  @override
  State<_QuantityPickerSheet> createState() => _QuantityPickerSheetState();
}

class _QuantityPickerSheetState extends State<_QuantityPickerSheet> {
  late int _value;
  late FixedExtentScrollController _wheelController;

  @override
  void initState() {
    super.initState();
    _value = widget.initialQuantity.clamp(0, widget.maxQuantity);
    _wheelController = FixedExtentScrollController(initialItem: _value);
  }

  @override
  void dispose() {
    _wheelController.dispose();
    super.dispose();
  }

  void _setValue(int next, {bool animateWheel = true}) {
    final clamped = next.clamp(0, widget.maxQuantity);
    if (clamped == _value) return;
    HapticFeedback.selectionClick();
    setState(() => _value = clamped);
    if (animateWheel && _wheelController.hasClients) {
      _wheelController.animateToItem(
        clamped,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sliderMax = _value >= 30
        ? (((_value + 10) / 10).ceil() * 10).clamp(1, widget.maxQuantity)
        : 30.clamp(1, widget.maxQuantity);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.itemName?.isNotEmpty == true
                            ? widget.itemName!
                            : 'Select Quantity',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FoamText.titleLg(color: AppColors.onSurface),
                      ),
                      if (widget.unitPrice != null)
                        Text(
                          '₦${Constants().currencyFormat(widget.unitPrice! * _value)} total',
                          style: FoamText.bodyMd(color: AppColors.primary),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '$_value',
                    style: FoamText.headlineMd(color: AppColors.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Quick increment chips
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final chipVal in [0, 5, 10])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: ActionChip(
                      label: Text(
                        chipVal == 0 ? 'Remove (0)' : '+$chipVal',
                        style: FoamText.labelMd(
                          color: chipVal == 0
                              ? AppColors.error
                              : AppColors.primary,
                        ),
                      ),
                      backgroundColor: chipVal == 0
                          ? AppColors.error.withValues(alpha: 0.08)
                          : AppColors.primaryTint.withValues(alpha: 0.6),
                      side: BorderSide.none,
                      onPressed: () => _setValue(
                        chipVal == 0 ? 0 : _value + chipVal,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            // Full-width precision slider
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.primary.withValues(alpha: 0.18),
                thumbColor: AppColors.primary,
              ),
              child: Slider(
                value: _value.clamp(0, sliderMax).toDouble(),
                min: 0,
                max: sliderMax.toDouble(),
                divisions: sliderMax,
                onChanged: (val) => _setValue(val.round()),
              ),
            ),
            // Scroll wheel picker (0..maxQuantity)
            SizedBox(
              height: 140,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint.withValues(alpha: 0.45),
                      borderRadius: FoamRadius.allMd,
                    ),
                  ),
                  ListWheelScrollView.useDelegate(
                    controller: _wheelController,
                    itemExtent: 40,
                    perspective: 0.004,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (idx) {
                      if (idx != _value) {
                        HapticFeedback.selectionClick();
                        setState(() => _value = idx);
                      }
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: widget.maxQuantity + 1,
                      builder: (context, index) {
                        final isSelected = index == _value;
                        return Center(
                          child: Text(
                            index == 0 ? '0 (Remove)' : '$index',
                            style: (isSelected
                                    ? FoamText.titleLg(color: AppColors.primary)
                                    : FoamText.bodyMd(
                                        color: AppColors.onSurfaceVariant))
                                .copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w400,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: FoamRadius.allLg,
                  ),
                  elevation: 0,
                ),
                onPressed: () => Navigator.pop(context, _value),
                child: Text(
                  _value == 0 ? 'Remove Item' : 'Set Quantity to $_value',
                  style: FoamText.labelLg(color: AppColors.onPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
