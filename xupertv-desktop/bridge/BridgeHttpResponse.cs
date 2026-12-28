using System;
using System.IO;
using System.Text;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private static bool SendJson(Stream ns, int code, string json, Func<bool> current = null)
        {
            return SendText(ns, code, "application/json; charset=utf-8", json, "", current);
        }

        private static bool SendText(Stream ns, int code, string contentType, string text,
            string extraHeaders = "", Func<bool> current = null)
        {
            return SendBytes(ns, code, contentType, Encoding.UTF8.GetBytes(text ?? ""), extraHeaders, current);
        }

        private static bool SendBytes(Stream ns, int code, string contentType, byte[] data,
            string extraHeaders = "", Func<bool> current = null, bool omitBody = false)
        {
            byte[] hb = BuildHttpResponseHeader(code, contentType, data.Length, extraHeaders);
            if (current != null && !current()) return false;
            ns.Write(hb, 0, hb.Length);
            // Si se revocó la propiedad durante el encabezado, no enviar el cuerpo.
            // La conexión se cierra con una respuesta incompleta, no un éxito válido.
            if (current != null && !current()) return false;
            if (!omitBody && data.Length > 0) ns.Write(data, 0, data.Length);
            return true;
        }

        private static byte[] BuildHttpResponseHeader(int code, string contentType,
            int contentLength, string extraHeaders)
        {
            string statusText = code == 200 ? "OK" : (code == 404 ? "Not Found" : (code == 503 ? "Service Unavailable" : "Error"));
            string head = string.Format(
                "HTTP/1.1 {0} {1}\r\nContent-Type: {2}\r\nContent-Length: {3}\r\n{4}Connection: close\r\n\r\n",
                code, statusText, contentType, contentLength, extraHeaders);
            return Encoding.ASCII.GetBytes(head);
        }
    }
}
