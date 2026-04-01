import 'dart:async';
import 'package:flutter/material.dart';

OverlayEntry? _toastEntry;
Timer? _toastTimer;

String friendlyErrorMessage(Object message) {
  final text = message.toString();
  return text.startsWith('Exception: ') ? text.substring('Exception: '.length) : text;
}

void showToast(
  BuildContext context,
  Object message, {
  bool isError = false,
  Duration duration = const Duration(seconds: 3),
}) {
  final overlay = Overlay.of(context);
  if (overlay == null) return;

  _toastTimer?.cancel();
  _toastEntry?.remove();

  final text = friendlyErrorMessage(message);
  final bg = isError ? const Color(0xFFB42318) : const Color(0xFF067647);

  _toastEntry = OverlayEntry(
    builder: (ctx) => Positioned(
      left: 16,
      right: 16,
      bottom: 24,
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          child: AnimatedOpacity(
            opacity: 1,
            duration: const Duration(milliseconds: 180),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 6)),
                ],
              ),
              child: Row(
                children: [
                  Icon(isError ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  overlay.insert(_toastEntry!);
  _toastTimer = Timer(duration, () {
    _toastEntry?.remove();
    _toastEntry = null;
  });
}

