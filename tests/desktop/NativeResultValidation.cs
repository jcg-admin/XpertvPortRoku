using System;
using System.Collections.Generic;
using System.IO;

namespace XpertvPortRoku.Tests
{
    // Adjudica la integridad de la transcripción sin ejecutar los casos.
    internal static class NativeResultValidation
    {
        private static bool IsResultMarker(string line, string marker)
        {
            return line.StartsWith(marker, StringComparison.Ordinal)
                && (line.Length == marker.Length || char.IsWhiteSpace(line[marker.Length]));
        }

        private static bool Collect(string path, bool standardOutput, HashSet<string> expected,
            Dictionary<string, string> results)
        {
            bool valid = true;
            foreach (string line in File.ReadLines(path))
            {
                string verdict;
                int prefix;
                if (line.StartsWith("PASS ", StringComparison.Ordinal)) { verdict = "PASS"; prefix = 5; }
                else if (line.StartsWith("FAIL ", StringComparison.Ordinal)) { verdict = "FAIL"; prefix = 5; }
                else if (line.StartsWith("NOT_RUN ", StringComparison.Ordinal)) { verdict = "NOT_RUN"; prefix = 8; }
                else
                {
                    if (IsResultMarker(line, "PASS") || IsResultMarker(line, "FAIL")
                        || IsResultMarker(line, "NOT_RUN"))
                    {
                        Console.Error.WriteLine("INVALID " + line);
                        valid = false;
                    }
                    continue;
                }
                int separator = verdict == "PASS" ? -1 : line.IndexOf(": ", prefix, StringComparison.Ordinal);
                string name = separator < 0 ? line.Substring(prefix) : line.Substring(prefix, separator - prefix);
                if (!expected.Contains(name) || results.ContainsKey(name) || ((verdict == "PASS") != standardOutput))
                {
                    Console.Error.WriteLine("INVALID " + line);
                    valid = false;
                    continue;
                }
                results.Add(name, verdict);
            }
            return valid;
        }

        internal static int Verify(string catalog, string stdout, string stderr, string processExit)
        {
            var expected = new HashSet<string>(StringComparer.Ordinal);
            string[] order = File.ReadAllLines(catalog);
            foreach (string name in order)
                if (string.IsNullOrWhiteSpace(name) || !expected.Add(name))
                {
                    Console.Error.WriteLine("INVALID CATALOG " + name);
                    return 3;
                }
            if (expected.Count == 0) return 3;
            var results = new Dictionary<string, string>(StringComparer.Ordinal);
            bool valid = Collect(stdout, true, expected, results);
            valid = Collect(stderr, false, expected, results) && valid;
            int failed = 0, unavailable = 0, missing = 0;
            foreach (string name in order)
            {
                string verdict;
                if (!results.TryGetValue(name, out verdict))
                {
                    Console.WriteLine("MISSING " + name);
                    missing++;
                    continue;
                }
                Console.WriteLine(verdict + " " + name);
                if (verdict == "FAIL") failed++;
                if (verdict == "NOT_RUN") unavailable++;
            }
            int requiredExit = failed > 0 ? 1 : unavailable > 0 ? 2 : 0;
            int observedExit;
            valid = valid && missing == 0 && int.TryParse(processExit, out observedExit)
                && observedExit == requiredExit;
            Console.WriteLine("EXPECTED=" + expected.Count + " OBSERVED=" + results.Count
                + " FAIL=" + failed + " NOT_RUN=" + unavailable + " MISSING=" + missing);
            return valid ? requiredExit : 3;
        }
    }
}
