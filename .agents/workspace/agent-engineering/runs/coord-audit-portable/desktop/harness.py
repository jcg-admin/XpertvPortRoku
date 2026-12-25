from pathlib import Path
src = Path("Bridge.original").read_text()
def block(start, end):
    return src[src.index(start):src.index(end)]
core = block("        private static bool IsCurrentOwner", "        private static string BuildVideoEncoderArguments")
writer = block("        private static bool SendJson", "        private static Dictionary<string, string> ToStrDict")
test = r'''
static void Check(string name, bool passed) {
    if (!passed) throw new Exception(name);
    Console.WriteLine("PASS " + name);
}
static int Main() {
    const string body = "{\"sid\":\"actual\",\"label\":\"México\"}";
    var wire = new MemoryStream();
    int phase = 0;
    bool sent = SendJson(wire, 200, body, () => CanSendSessionResponse(
        true, 7, 7, "actual", "actual", phase++ == 0 ? 15499 : 15500));
    string seen = Encoding.UTF8.GetString(wire.ToArray());
    Check("Deadline crosses during header, suppressing JSON body", !sent &&
        phase == 2 && seen.EndsWith("\r\n\r\n") &&
        seen.Contains("Content-Length: " + Encoding.UTF8.GetByteCount(body) + "\r\n"));
    foreach (int replacement in new [] {1, 2, 3}) {
        wire = new MemoryStream();
        phase = 0;
        sent = SendJson(wire, 200, body, () => {
            bool first = phase++ == 0;
            return CanSendSessionResponse(first || replacement != 3,
                !first && replacement == 1 ? 8 : 7, 7,
                !first && replacement == 2 ? "next" : "actual", "actual", 15499);
        });
        seen = Encoding.UTF8.GetString(wire.ToArray());
        Check("Composed response guard suppresses late change " + replacement,
            !sent && phase == 2 && seen.EndsWith("\r\n\r\n"));
    }
    wire = new MemoryStream();
    sent = SendJson(wire, 200, body, () => CanSendSessionResponse(
        true, 7, 7, "actual", "actual", 15499));
    byte[] bytes = wire.ToArray();
    seen = Encoding.UTF8.GetString(bytes);
    int offset = seen.IndexOf("\r\n\r\n", StringComparison.Ordinal);
    Check("Current JSON uses UTF-8 byte count and complete payload",
        sent && seen.Substring(offset + 4) == body &&
        seen.Contains("Content-Length: " + (bytes.Length - offset - 4) + "\r\n"));
    return 0;
}
'''
Path("Harness.cs").write_text("using System; using System.IO; using System.Text; class Harness {\n"+core+writer+test+"}\n")
