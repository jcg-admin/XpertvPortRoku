namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private static bool IsCurrentOwner(bool isRunning, long epoch, long owner)
        {
            return isRunning && epoch == owner;
        }

        private static bool IsSessionBudgetAvailable(long elapsedMilliseconds)
        {
            return elapsedMilliseconds < 15500;
        }

        private static bool CanSendSessionResponse(bool isRunning, long epoch,
            long owner, string activeSid, string requestedSid, long elapsedMilliseconds)
        {
            return IsCurrentOwner(isRunning, epoch, owner) &&
                activeSid == requestedSid && IsSessionBudgetAvailable(elapsedMilliseconds);
        }

        private static bool CanReplaceSession(bool isRunning, long epoch,
            long? admissionEpoch, string activeSid, string expectedSid)
        {
            return (!admissionEpoch.HasValue ||
                IsCurrentOwner(isRunning, epoch, admissionEpoch.Value)) &&
                (expectedSid == null || expectedSid == activeSid);
        }
    }
}
