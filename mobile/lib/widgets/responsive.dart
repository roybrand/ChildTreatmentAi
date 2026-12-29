import 'dart:math' as math;

import 'package:flutter/material.dart';

/// From this width up the app is on a tablet or a computer, and navigation moves to the side.
const wideLayoutWidth = 840.0;

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wideLayoutWidth;

/// A scrolling list whose content sits in a centred column, and which takes the whole width of the page.
///
/// The list itself is full width and the space at the sides is padding, so the mouse wheel and the
/// scroll bar work from anywhere on the page. A list inside a narrow centred box scrolls only while the
/// pointer is over the box, and on a wide screen the empty sides then seem not to scroll at all.
class CenteredListView extends StatelessWidget {
  const CenteredListView({
    super.key,
    required this.children,
    this.maxWidth = 860,
    this.padding = const EdgeInsets.all(16),
    this.shrinkWrap = false,
    this.controller,
  });

  final List<Widget> children;
  final ScrollController? controller;

  /// The widest the column of content may be, with its own padding inside.
  final double maxWidth;
  final EdgeInsets padding;

  /// True for a short page that is centred up and down instead of filling the height.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.maxWidth.isFinite ? math.max(0.0, (box.maxWidth - maxWidth) / 2) : 0.0;
        return ListView(
          controller: controller,
          shrinkWrap: shrinkWrap,
          padding: EdgeInsets.fromLTRB(padding.left + side, padding.top, padding.right + side, padding.bottom),
          children: children,
        );
      },
    );
  }
}

/// Like [CenteredListView], but every child is built at once, so a page can jump to any part of itself.
/// For pages of moderate length, such as the home page.
class CenteredScrollView extends StatelessWidget {
  const CenteredScrollView({
    super.key,
    required this.children,
    this.controller,
    this.maxWidth = 860,
    this.padding = const EdgeInsets.all(16),
  });

  final List<Widget> children;
  final ScrollController? controller;
  final double maxWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.maxWidth.isFinite ? math.max(0.0, (box.maxWidth - maxWidth) / 2) : 0.0;
        return SingleChildScrollView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(padding.left + side, padding.top, padding.right + side, padding.bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        );
      },
    );
  }
}

/// Keeps content in a centred column, so lines stay readable on a wide screen.
/// On a phone the column is the full width and this changes nothing.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = reading});

  /// Conversations, lists, and long text.
  static const reading = 760.0;

  /// Forms with a few fields.
  static const form = 560.0;

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
