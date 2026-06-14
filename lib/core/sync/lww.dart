/// Outcome of a Last-Write-Wins comparison between a local and cloud record.
enum MergeChoice { takeCloud, takeLocal, inSync }

/// Decides which side wins given each side's "last updated" clock. Pure and
/// side-effect free so the conflict policy can be unit-tested directly.
MergeChoice lwwChoice(DateTime localUpdated, DateTime cloudUpdated) {
  if (cloudUpdated.isAfter(localUpdated)) return MergeChoice.takeCloud;
  if (localUpdated.isAfter(cloudUpdated)) return MergeChoice.takeLocal;
  return MergeChoice.inSync;
}
