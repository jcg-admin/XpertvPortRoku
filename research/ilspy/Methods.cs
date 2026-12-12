using System;
using System.IO;
using System.Reflection.Metadata;
using System.Reflection.Metadata.Ecma335;
using ICSharpCode.Decompiler;
using ICSharpCode.Decompiler.Metadata;
using ICSharpCode.Decompiler.CSharp;

class Methods {
    static void Main(string[] args) {
        var settings = new DecompilerSettings { ThrowOnAssemblyResolveErrors = false };
        var resolver = new UniversalAssemblyResolver(args[0], false, ".NETFramework,Version=v4.8");
        resolver.AddSearchDirectory(args[3]);
        var reader = new CSharpDecompiler(args[0], resolver, settings);
        for (int i = 1; i <= int.Parse(args[1]); i++) {
            EntityHandle handle = MetadataTokens.MethodDefinitionHandle(i);
            string text = reader.DecompileAsString(new [] { handle });
            File.WriteAllText(Path.Combine(args[2], MetadataTokens.GetToken(handle).ToString("x8") + ".cs"), text);
        }
    }
}
