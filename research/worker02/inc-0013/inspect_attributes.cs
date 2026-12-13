// Usa el lector de metadatos del SDK sin cargar ni ejecutar el PE inspeccionado.
using System;
using System.IO;
using System.Linq;
using System.Reflection.Metadata;
using System.Reflection.PortableExecutable;
using System.Security.Cryptography;
using System.Text.Json;

internal static class InspectAttributes {
    static string Hash(byte[] bytes) => Convert.ToHexString(SHA256.HashData(bytes)).ToLowerInvariant();
    static string TypeName(MetadataReader r, EntityHandle h) {
        if (h.Kind == HandleKind.TypeReference) {
            var t = r.GetTypeReference((TypeReferenceHandle)h);
            return r.GetString(t.Namespace) + "." + r.GetString(t.Name);
        }
        if (h.Kind == HandleKind.TypeDefinition) {
            var t = r.GetTypeDefinition((TypeDefinitionHandle)h);
            return r.GetString(t.Namespace) + "." + r.GetString(t.Name);
        }
        return h.Kind.ToString();
    }
    static object Read(string path) {
        using var stream = File.OpenRead(path);
        using var pe = new PEReader(stream);
        var r = pe.GetMetadataReader();
        var a = r.GetAssemblyDefinition();
        var attrs = a.GetCustomAttributes().Select(h => {
            var c = r.GetCustomAttribute(h);
            var type = c.Constructor.Kind == HandleKind.MemberReference
                ? TypeName(r, r.GetMemberReference((MemberReferenceHandle)c.Constructor).Parent)
                : c.Constructor.Kind == HandleKind.MethodDefinition
                ? TypeName(r, r.GetMethodDefinition((MethodDefinitionHandle)c.Constructor).GetDeclaringType())
                : c.Constructor.Kind.ToString();
            var blob = r.GetBlobReader(c.Value);
            string value = null;
            if (type == "System.Reflection.AssemblyInformationalVersionAttribute") {
                if (blob.ReadUInt16() != 1) throw new InvalidDataException("Prolog inválido");
                value = blob.ReadSerializedString();
            }
            return new { type, value, blob_sha256 = Hash(r.GetBlobBytes(c.Value)) };
        }).ToArray();
        var references = r.AssemblyReferences.Select(h => {
            var reference = r.GetAssemblyReference(h);
            return new { name = r.GetString(reference.Name), version = reference.Version.ToString(), flags = (int)reference.Flags };
        }).ToArray();
        return new { path, sha256 = Hash(File.ReadAllBytes(path)), name = r.GetString(a.Name), version = a.Version.ToString(),
            mvid = r.GetGuid(r.GetModuleDefinition().Mvid), references, attributes = attrs };
    }
    static void Main(string[] args) {
        Console.WriteLine(JsonSerializer.Serialize(args.Select(Read).ToArray(), new JsonSerializerOptions { WriteIndented = true }));
    }
}
