import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';
import 'package:textfield_tags/textfield_tags.dart';

class AuctionTagWidget extends StatefulWidget {
  /// Optional externally-owned controller. When provided, the parent is
  /// responsible for disposing it; this widget will not. When null, the
  /// widget creates and disposes its own internal controller.
  final TextfieldTagsController? controller;
  final List<String> initialTags;
  final ValueChanged<List<String>>? onTagsChanged;
  final String? hintText;
  final List<String> textSeparators;

  const AuctionTagWidget({
    super.key,
    this.controller,
    this.initialTags = const [],
    this.onTagsChanged,
    this.hintText,
    this.textSeparators = const [' ', ','],
  });

  @override
  State<AuctionTagWidget> createState() => _AuctionTagWidgetState();
}

class _AuctionTagWidgetState extends State<AuctionTagWidget> {
  TextfieldTagsController? _internalController;
  List<String> _lastTags = const [];

  TextfieldTagsController get _controller => widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextfieldTagsController();
    }
    _lastTags = List<String>.from(widget.initialTags);
  }

  @override
  void dispose() {
    // Only dispose the controller we created; never an externally-owned one.
    _internalController?.dispose();
    super.dispose();
  }

  void _notifyIfChanged(List<String> tags) {
    if (listEquals(_lastTags, tags)) return;
    _lastTags = List<String>.from(tags);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onTagsChanged?.call(_lastTags);
    });
  }

  @override
  Widget build(BuildContext context) {
    return TextFieldTags(
      textfieldTagsController: _controller,
      initialTags: widget.initialTags.isNotEmpty ? widget.initialTags : const [],
      textSeparators: widget.textSeparators,
      letterCase: LetterCase.normal,
      validator: (String? tag) => _handleYouAlreadyEnteredThatValidator(tag, context),
      inputfieldBuilder: (context, tec, fn, error, onChanged, onSubmitted) {
        return (context, sc, tags, onTagDelete) => _buildTagField(
          context, tec, fn, error, onChanged, onSubmitted, sc, tags, onTagDelete,
        );
      },
    );
  }

  Widget _buildTagField(
    BuildContext context,
    TextEditingController tec,
    FocusNode fn,
    String? error,
    void Function(String value)? onChanged,
    void Function(String value)? onSubmitted,
    ScrollController sc,
    List<String> tags,
    void Function(String tag) onTagDelete,
  ) {
    _notifyIfChanged(tags);
    return TextField(
      controller: tec,
      focusNode: fn,
      decoration: _buildDecoration(context, error, tags, sc, onTagDelete),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }

  InputDecoration _buildDecoration(
    BuildContext context,
    String? error,
    List<String> tags,
    ScrollController sc,
    void Function(String tag) onTagDelete,
  ) {
    return InputDecoration(
      isDense: true,
      border: _outlineBorder(context),
      enabledBorder: _enabledOutlineBorder(context),
      focusedBorder: _focusedOutlineBorder(context),
      helperText: '',
      helperStyle: TextStyle(color: Theme.of(context).primaryColor),
      hintText: _controller.hasTags ? '' : (widget.hintText ?? getTranslated('enter_tag', context) ?? 'Enter tag...'),
      hintStyle: titilliumRegular.copyWith(color: Theme.of(context).hintColor),
      errorText: error,
      prefixIconConstraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.74),
      prefixIcon: tags.isNotEmpty
          ? _buildTagsPrefix(context, sc, tags, onTagDelete)
          : null,
    );
  }

  OutlineInputBorder _outlineBorder(BuildContext context) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      borderSide: BorderSide(color: Theme.of(context).primaryColor.withValues(alpha: .25)),
    );
  }

  OutlineInputBorder _enabledOutlineBorder(BuildContext context) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      borderSide: BorderSide(color: Theme.of(context).primaryColor.withValues(alpha: .25), width: .75),
    );
  }

  OutlineInputBorder _focusedOutlineBorder(BuildContext context) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      borderSide: BorderSide(color: Theme.of(context).primaryColor),
    );
  }

  SingleChildScrollView _buildTagsPrefix(
    BuildContext context,
    ScrollController sc,
    List<String> tags,
    void Function(String tag) onTagDelete,
  ) {
    return SingleChildScrollView(
      controller: sc,
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tags.map((String? tag) {
          return _buildTagChip(context, tag, onTagDelete);
        }).toList(),
      ),
    );
  }

  Container _buildTagChip(
    BuildContext context,
    String? tag,
    void Function(String tag) onTagDelete,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(Dimensions.radiusExtraLarge)),
        color: Theme.of(context).primaryColor,
      ),
      margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeSmall,
        vertical: Dimensions.paddingSizeExtraSmall,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('$tag', style: const TextStyle(color: Colors.white)),
          const SizedBox(width: 4.0),
          InkWell(
            splashColor: Colors.transparent,
            child: const Icon(Icons.cancel, size: 14.0, color: Color.fromARGB(255, 233, 233, 233)),
            onTap: () => onTagDelete(tag!),
          ),
        ],
      ),
    );
  }

  String? _handleYouAlreadyEnteredThatValidator(String? tag, BuildContext context) {
    if (tag != null && (_controller.getTags?.contains(tag) ?? false)) {
      return getTranslated('you_already_entered_that', context) ?? 'You already entered that';
    }
    return null;
  }
}
