/// Default Generative / Pass-through head for Gemma foundation models.
class DeepTaiDefaultHead {
  final String modelName;

  DeepTaiDefaultHead({this.modelName = 'Gemma-2B-OnDevice'});

  /// Formats prompt context and direct response.
  String formatPrompt({
    required String systemInstruction,
    required String userInput,
    Map<String, dynamic>? contextMetadata,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('<start_of_turn>user');
    buffer.writeln(systemInstruction);
    if (contextMetadata != null && contextMetadata.isNotEmpty) {
      buffer.writeln('Context: $contextMetadata');
    }
    buffer.writeln(userInput);
    buffer.writeln('<end_of_turn>');
    buffer.writeln('<start_of_turn>model');
    return buffer.toString();
  }
}
