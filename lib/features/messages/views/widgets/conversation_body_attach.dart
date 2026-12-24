part of 'conversation_body.dart';

extension _ConversationBodyAttach on _ConversationBodyState {
  Future<void> _attach() async {
    final AttachChoice? choice = await showMessagesAttachSheet(
      context,
      widget.attachments,
    );
    if (choice == null || !mounted) return;
    if (choice.source == AttachSource.home) {
      unawaited(widget.controller.sendProperty(choice.propertyId!));
      return;
    }
    widget.attachments.clearError();
    final List<Uint8List> images = choice.source == AttachSource.camera
        ? await widget.attachments.camera()
        : await widget.attachments.gallery();
    if (!mounted) return;
    if (widget.attachments.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(widget.attachments.error!)));
    }
    for (final Uint8List image in images) {
      if (!mounted) return;
      await widget.controller.sendImage(image);
    }
  }
}
