using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;

namespace XuperTvBridge
{
    internal static class BridgeAudioMapping
    {
        private sealed class AudioTrack
        {
            public int Index;
            public string Tag;
            public string Title = "";
            public string Language;
            public int Priority;
        }

        private static string SanitizeIsoLang(string raw)
        {
            string tag = (raw ?? "").Trim().ToLowerInvariant().Split('-', '_')[0];
            switch (tag)
            {
                case "es": case "spanish": case "español": case "latino": case "latam": case "castellano": return "spa";
                case "en": case "english": case "inglés": return "eng";
                case "fr": case "fre": case "french": return "fra";
                case "de": case "ger": return "deu";
                case "pt": case "portuguese": return "por";
                case "ja": case "jp": return "jpn";
                case "it": return "ita";
                default: return Regex.IsMatch(tag, "^[a-z]{3}$") ? tag : "und";
            }
        }

        private static void ClassifyAudioTrack(AudioTrack track, string hint)
        {
            string tag = track.Tag;
            if (SanitizeIsoLang(tag) == "und" && !string.IsNullOrWhiteSpace(hint)) tag = hint;
            string text = (tag + " " + track.Title).ToLowerInvariant().Replace('_', '-');
            string lang = SanitizeIsoLang(tag);
            bool latin = Regex.IsMatch(text, @"\b(latino|latam|es-419|es-mx|latinoam[eé]rica)\b");
            bool spain = Regex.IsMatch(text, @"\b(castellano|es-es)\b");
            if (lang == "und")
            {
                if (latin || spain || Regex.IsMatch(text, @"\b(espa[nñ]ol|spanish|spa)\b")) lang = "spa";
                else if (Regex.IsMatch(text, @"\b(english|ingl[eé]s)\b")) lang = "eng";
            }
            track.Language = lang;
            track.Priority = lang == "spa" ? (latin ? 0 : spain ? 2 : 1)
                : lang == "eng" ? 3 : lang == "por" ? 5 : 4;
        }

        internal static string AudioMap(string report, string hints)
        {
            // Si una línea de audio es ambigua, conservar todas las pistas en su orden original.
            var tracks = new List<AudioTrack>();
            var streamIndices = new HashSet<int>();
            AudioTrack current = null;
            foreach (string raw in report.Split('\n'))
            {
                string line = raw.Trim();
                if (line.StartsWith("Stream #", StringComparison.Ordinal))
                {
                    current = null;
                    if (!line.Contains("Audio:")) continue;
                    Match stream = Regex.Match(line, @"^Stream #0:([0-9]+)(?:\[[^\]]+\])?(?:\(([^)]*)\))?:\s*Audio:");
                    int streamIndex;
                    if (!stream.Success || tracks.Count >= 32 ||
                        !int.TryParse(stream.Groups[1].Value, out streamIndex) || !streamIndices.Add(streamIndex))
                        return "-map 0:a?";
                    current = new AudioTrack { Index = tracks.Count, Tag = stream.Groups[2].Value };
                    tracks.Add(current);
                }
                else if (current != null)
                {
                    Match field = Regex.Match(line, @"^(language|title|handler_name)\s*:\s*(.+)$", RegexOptions.IgnoreCase);
                    if (!field.Success) continue;
                    if (field.Groups[1].Value.Equals("language", StringComparison.OrdinalIgnoreCase))
                        current.Tag = field.Groups[2].Value;
                    else current.Title += " " + field.Groups[2].Value;
                }
            }
            if (tracks.Count == 0) return "-map 0:a?";
            string[] labels = (hints ?? "").Split(',', ';', '|', '/');
            foreach (var t in tracks) ClassifyAudioTrack(t, t.Index < labels.Length ? labels[t.Index] : "");
            tracks.Sort((a, b) => a.Priority == b.Priority ? a.Index.CompareTo(b.Index) : a.Priority.CompareTo(b.Priority));
            var map = new StringBuilder();
            for (int i = 0; i < tracks.Count; i++)
            {
                var track = tracks[i];
                map.AppendFormat(" -map 0:a:{0}? -disposition:a:{1} {2}", track.Index, i, i == 0 ? "default" : "0");
                if (track.Language != "und") map.AppendFormat(" -metadata:s:a:{0} language={1}", i, track.Language);
            }
            return map.ToString().Trim();
        }
    }
}
