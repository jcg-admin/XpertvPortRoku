using System;
using System.IO;
using System.Reflection.Metadata;
using System.Reflection.PortableExecutable;
internal static class AssemblyIdentityReader
{
    private static void Main(string[] args)
    {
        foreach (string path in args)
        {
            using (var stream = File.OpenRead(path))
            using (var pe = new PEReader(stream))
            {
                var md = pe.GetMetadataReader();
                var assembly = md.GetAssemblyDefinition();
                Console.WriteLine(Path.GetFileName(path));
                Console.WriteLine("Assembly=" + md.GetString(assembly.Name) + ", Version=" + assembly.Version);
                Console.WriteLine("MVID=" + md.GetGuid(md.GetModuleDefinition().Mvid));
                Console.WriteLine("Machine=" + pe.PEHeaders.CoffHeader.Machine + "; Magic=" + pe.PEHeaders.PEHeader.Magic + "; CLR flags=" + pe.PEHeaders.CorHeader.Flags + "; Metadata=" + md.MetadataVersion);
                Console.WriteLine("Methods=" + md.MethodDefinitions.Count + "; Types=" + md.TypeDefinitions.Count);
                foreach (var handle in md.AssemblyReferences)
                {
                    var reference = md.GetAssemblyReference(handle);
                    Console.WriteLine(md.GetString(reference.Name) + ", Version=" + reference.Version + ", Token=" + BitConverter.ToString(md.GetBlobBytes(reference.PublicKeyOrToken)).Replace("-", ""));
                }
            }
        }
    }
}
