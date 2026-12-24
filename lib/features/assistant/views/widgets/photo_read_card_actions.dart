// ignore_for_file: invalid_use_of_protected_member

part of 'photo_read_card.dart';

extension _PhotoReadCardActions on _PhotoReadCardState {
  void _startEdit(PhotoReadField field, String? value) {
    if (_editing != null && _editing != field.key) {
      final PhotoReadField? open = _fields.firstWhereOrNull(
        (PhotoReadField item) => item.key == _editing,
      );
      if (open != null && !_commit(open)) return;
    }
    setState(() {
      _editing = field.key;
      _draft = field.editText?.call(_current!) ?? value ?? '';
      _prefill = _draft;
      _editorController.value = TextEditingValue(
        text: _draft,
        selection: TextSelection.collapsed(offset: _draft.length),
      );
      _error = null;
    });
  }

  void _choose(PhotoReadField field, String choice) {
    final PhotoListing? listing = _current;
    if (listing == null) return;
    setState(() {
      _write((PhotoListing item) => field.write!(item, choice));
      _editing = null;
    });
  }

  Future<void> _confirm() async {
    if (_busy) return;
    if (_editing != null) {
      final PhotoReadField? field = _fields
          .where((item) => item.key == _editing)
          .firstOrNull;
      if (field != null) _commit(field);
      if (_editing != null) return;
    }
    final bool changed = _hasChanges;
    _show(false);
    if (changed) {
      await widget.controller.confirmListings(
        widget.message.id,
        _edited.values.toList(growable: false),
      );
    }
  }

  Future<void> _sendOther() async {
    await chooseAssistantPhotoSource(
      context,
      hasCamera: widget.controller.hasCamera,
      onSelected: (PhotoSourceChoice choice) =>
          choice == PhotoSourceChoice.camera
          ? widget.controller.addFromCamera()
          : widget.controller.addFromGallery(),
    );
  }

  bool _isUsable(int number) => _edited[number]?.usable == true;

  bool get _busy => widget.controller.busy;

  bool get _hasChanges => _edited.keys.any((int key) {
    final PhotoListing? before = _original[key];
    final PhotoListing? after = _edited[key];
    return before == null || after == null || !_sameListing(before, after);
  });

  bool _sameListing(PhotoListing left, PhotoListing right) =>
      left.image == right.image &&
      left.isProperty == right.isProperty &&
      left.readable == right.readable &&
      left.code == right.code &&
      left.title == right.title &&
      left.transactionType == right.transactionType &&
      left.propertyType == right.propertyType &&
      left.priceVnd == right.priceVnd &&
      left.areaM2 == right.areaM2 &&
      left.bedrooms == right.bedrooms &&
      left.location == right.location &&
      left.legal == right.legal;

  void _selectTab(int number) {
    if (_tab == number) return;
    if (_editing != null) {
      final PhotoReadField? field = _fields.firstWhereOrNull(
        (PhotoReadField item) => item.key == _editing,
      );
      if (field != null && !_commit(field)) return;
    }
    setState(() {
      _tab = number;
      _error = null;
    });
  }

  /// Several photos of one home share their data, so all of them change.
  void _write(PhotoListing Function(PhotoListing item) change) {
    final bool same =
        widget.message.photoAnswer!.relation == PhotoRelation.same;
    _edited = <int, PhotoListing>{
      for (final MapEntry<int, PhotoListing> entry in _edited.entries)
        entry.key: entry.key == _tab || (same && entry.value.usable)
            ? change(entry.value)
            : entry.value,
    };
  }

  bool _commit(PhotoReadField field) {
    final PhotoListing? listing = _current;
    if (listing == null) return false;
    // A choice is written when it is tapped, and an untouched text may be
    // something the parser refuses: both only close the row.
    if (field.parseAndWrite == null || _draft == _prefill) {
      setState(() {
        _editing = null;
        _error = null;
      });
      return true;
    }
    try {
      setState(() {
        _write((PhotoListing item) => field.parseAndWrite!(item, _draft));
        _editing = null;
        _error = null;
      });
      return true;
    } on PhotoEditException catch (exception) {
      setState(() => _error = exception.message);
      return false;
    }
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;

  T? firstWhereOrNull(bool Function(T item) test) {
    for (final T item in this) {
      if (test(item)) return item;
    }
    return null;
  }
}
