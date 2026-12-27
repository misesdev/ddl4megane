import 'at_command.dart';

/// Como o adaptador reagiu a um unico comando AT do teste de capacidade.
enum AtCommandOutcome { accepted, rejected, noResponse }

class AtCommandTestResult {
  const AtCommandTestResult(this.command, this.outcome, this.rawResponse);

  final AtCommand command;
  final AtCommandOutcome outcome;
  final String rawResponse;
}
