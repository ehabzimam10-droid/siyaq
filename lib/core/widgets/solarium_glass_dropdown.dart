import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/colors.dart';

/// Single option item for [SolariumGlassDropdown].
class SolariumDropdownItem<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  const SolariumDropdownItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });
}

/// Luxury frosted-glass dropdown menu that stays strictly bounded inside mobile
/// and desktop viewports in both RTL (Arabic) and LTR (English) directions.
class SolariumGlassDropdown<T> extends StatefulWidget {
  final T? value;
  final List<SolariumDropdownItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? hintText;
  final double borderRadius;
  final EdgeInsetsGeometry? contentPadding;
  final bool compact;
  final double? minPopupWidth;
  final Color? accentColor;
  final TextStyle? textStyle;

  const SolariumGlassDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hintText,
    this.borderRadius = 16.0,
    this.contentPadding,
    this.compact = false,
    this.minPopupWidth,
    this.accentColor,
    this.textStyle,
  });

  @override
  State<SolariumGlassDropdown<T>> createState() =>
      _SolariumGlassDropdownState<T>();
}

class _SolariumGlassDropdownState<T> extends State<SolariumGlassDropdown<T>>
    with SingleTickerProviderStateMixin {
  final GlobalKey _triggerKey = GlobalKey();
  OverlayEntry? _overlayEntry;
  late final AnimationController _animController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
      reverseDuration: const Duration(milliseconds: 160),
    );
    _scaleAnim = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _removeOverlayImmediate();
    _animController.dispose();
    super.dispose();
  }

  void _removeOverlayImmediate() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isOpen = false;
  }

  Future<void> _closeMenu() async {
    if (!_isOpen) return;
    if (mounted) {
      setState(() => _isOpen = false);
    }
    try {
      await _animController.reverse();
    } catch (_) {}
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _toggleMenu() {
    if (widget.onChanged == null || widget.items.isEmpty) return;
    if (_isOpen) {
      _closeMenu();
    } else {
      _openMenu();
    }
  }

  void _openMenu() {
    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final overlay = Overlay.of(context);
    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    if (overlayBox == null) return;

    final triggerSize = renderBox.size;
    final triggerOffset = renderBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final screenSize = MediaQuery.of(context).size;
    final viewPadding = MediaQuery.of(context).padding;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;

    const double margin = 12.0;
    final double maxAllowedWidth = math.max(160.0, screenWidth - (margin * 2));
    final double desiredMinWidth = widget.minPopupWidth ?? (widget.compact ? 220.0 : triggerSize.width);
    final double popupWidth = math.min(
      math.max(triggerSize.width, desiredMinWidth),
      maxAllowedWidth,
    );

    final isRtl = Directionality.of(context) == TextDirection.rtl;
    double left = isRtl
        ? triggerOffset.dx + triggerSize.width - popupWidth
        : triggerOffset.dx;
    left = left.clamp(margin, math.max(margin, screenWidth - popupWidth - margin));

    const double itemEstimatedHeight = 48.0;
    const double maxPopupHeight = 280.0;
    final double estimatedMenuHeight = math.min(
      maxPopupHeight,
      (widget.items.length * itemEstimatedHeight) + 16.0,
    );

    final double spaceBelow =
        screenHeight - viewPadding.bottom - (triggerOffset.dy + triggerSize.height) - 10.0;
    final double spaceAbove = triggerOffset.dy - viewPadding.top - 10.0;

    final bool showAbove =
        spaceBelow < estimatedMenuHeight && spaceAbove > spaceBelow;
    final double availableHeight = math.max(
      140.0,
      math.min(maxPopupHeight, showAbove ? spaceAbove : spaceBelow),
    );

    final double top = showAbove
        ? math.max(
            viewPadding.top + 8.0,
            triggerOffset.dy - math.min(estimatedMenuHeight, availableHeight) - 6.0,
          )
        : triggerOffset.dy + triggerSize.height + 6.0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.accentColor ??
        (isDark ? SiyaqColors.accentGold : const Color(0xFFB45309));

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeMenu,
                child: const SizedBox.expand(),
              ),
            ),
            Positioned(
              left: left,
              top: top,
              width: popupWidth,
              child: Material(
                color: Colors.transparent,
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: ScaleTransition(
                    scale: _scaleAnim,
                    alignment: showAbove
                        ? (isRtl ? Alignment.bottomRight : Alignment.bottomLeft)
                        : (isRtl ? Alignment.topRight : Alignment.topLeft),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: availableHeight),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xEB0F172A)
                                  : const Color(0xF5FFFFFF),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.16)
                                    : const Color(0xFFE2E8F0),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black
                                      .withOpacity(isDark ? 0.45 : 0.14),
                                  blurRadius: 24,
                                  spreadRadius: -2,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 6,
                              ),
                              shrinkWrap: true,
                              itemCount: widget.items.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                color: isDark
                                    ? Colors.white.withOpacity(0.06)
                                    : const Color(0xFFF1F5F9),
                              ),
                              itemBuilder: (ctx, index) {
                                final item = widget.items[index];
                                final isSelected = item.value == widget.value;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    widget.onChanged?.call(item.value);
                                    _closeMenu();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? accent.withOpacity(
                                              isDark ? 0.18 : 0.11,
                                            )
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        if (item.icon != null) ...[
                                          Icon(
                                            item.icon,
                                            size: 17,
                                            color: isSelected
                                                ? accent
                                                : (isDark
                                                    ? Colors.white60
                                                    : const Color(0xFF64748B)),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                item.label,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: widget.compact
                                                      ? 12.5
                                                      : 13.5,
                                                  fontWeight: isSelected
                                                      ? FontWeight.bold
                                                      : FontWeight.w500,
                                                  color: isSelected
                                                      ? accent
                                                      : (isDark
                                                          ? Colors.white
                                                          : const Color(
                                                              0xFF0F172A,
                                                            )),
                                                ),
                                              ),
                                              if (item.subtitle != null &&
                                                  item.subtitle!.isNotEmpty) ...[
                                                const SizedBox(height: 2),
                                                Text(
                                                  item.subtitle!,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: isDark
                                                        ? Colors.white54
                                                        : const Color(
                                                            0xFF64748B,
                                                          ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 8),
                                          Icon(
                                            Icons.check_rounded,
                                            size: 16,
                                            color: accent,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    overlay.insert(_overlayEntry!);
    setState(() => _isOpen = true);
    _animController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.accentColor ??
        (isDark ? SiyaqColors.accentGold : const Color(0xFFB45309));

    SolariumDropdownItem<T>? selectedItem;
    for (final item in widget.items) {
      if (item.value == widget.value) {
        selectedItem = item;
        break;
      }
    }

    final displayLabel =
        selectedItem?.label ?? widget.hintText ?? '';

    return InkWell(
      key: _triggerKey,
      onTap: _toggleMenu,
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: widget.contentPadding ??
                EdgeInsets.symmetric(
                  horizontal: widget.compact ? 10 : 14,
                  vertical: widget.compact ? 7 : 12,
                ),
            decoration: BoxDecoration(
              color: isDark
                  ? (_isOpen
                      ? Colors.white.withOpacity(0.10)
                      : Colors.white.withOpacity(0.06))
                  : (_isOpen
                      ? Colors.white.withOpacity(0.92)
                      : const Color(0xCCFFFFFF)),
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(
                color: _isOpen
                    ? accent.withOpacity(0.75)
                    : (isDark
                        ? Colors.white.withOpacity(0.14)
                        : const Color(0xFFCBD5E1)),
                width: _isOpen ? 1.4 : 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: widget.compact ? MainAxisSize.min : MainAxisSize.max,
              children: [
                if (selectedItem?.icon != null) ...[
                  Icon(
                    selectedItem!.icon,
                    size: widget.compact ? 15 : 18,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  fit: widget.compact ? FlexFit.loose : FlexFit.tight,
                  child: Text(
                    displayLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: widget.textStyle ??
                        TextStyle(
                          fontSize: widget.compact ? 12 : 13.5,
                          fontWeight: FontWeight.w600,
                          color: selectedItem != null
                              ? (isDark ? Colors.white : const Color(0xFF0F172A))
                              : (isDark
                                  ? Colors.white54
                                  : const Color(0xFF64748B)),
                        ),
                  ),
                ),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: _isOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: widget.compact ? 18 : 20,
                    color: _isOpen
                        ? accent
                        : (isDark ? Colors.white70 : const Color(0xFF475569)),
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
