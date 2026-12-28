namespace XuperTvBridge
{
    internal static class BridgeSessionPolicy
    {
        internal static bool IsCurrentOwner(bool isRunning, long epoch, long owner)
        {
            return isRunning && epoch == owner;
        }

        internal static bool IsSessionBudgetAvailable(long elapsedMilliseconds)
        {
            return elapsedMilliseconds < 15500;
        }

        internal static bool CanAdvanceSession(bool isRunning, long epoch,
            long owner, long elapsedMilliseconds)
        {
            return IsCurrentOwner(isRunning, epoch, owner) &&
                IsSessionBudgetAvailable(elapsedMilliseconds);
        }

        internal static bool CanSendSessionResponse(bool isRunning, long epoch,
            long owner, string activeSid, string requestedSid, long elapsedMilliseconds)
        {
            return CanAdvanceSession(isRunning, epoch, owner, elapsedMilliseconds) &&
                activeSid == requestedSid;
        }

        internal static bool CanReplaceSession(bool isRunning, long epoch,
            long? admissionEpoch, string activeSid, string expectedSid)
        {
            return (!admissionEpoch.HasValue ||
                IsCurrentOwner(isRunning, epoch, admissionEpoch.Value)) &&
                (expectedSid == null || expectedSid == activeSid);
        }
    }
}
