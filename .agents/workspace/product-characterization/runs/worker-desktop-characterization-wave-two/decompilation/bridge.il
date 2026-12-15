// IL code: XuperTV-Puente-PC
.class private auto ansi '<Module>'
{
} // end of class <Module>

.class private auto ansi abstract sealed beforefieldinit XuperTvBridge.Program
	extends [mscorlib]System.Object
{
	// Methods
	.method private hidebysig static 
		void Main () cil managed 
	{
		.custom instance void [mscorlib]System.STAThreadAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2050
		// Header size: 1
		// Code size: 22 (0x16)
		.maxstack 8
		.entrypoint

		IL_0000: call void [System.Windows.Forms]System.Windows.Forms.Application::EnableVisualStyles()
		IL_0005: ldc.i4.0
		IL_0006: call void [System.Windows.Forms]System.Windows.Forms.Application::SetCompatibleTextRenderingDefault(bool)
		IL_000b: newobj instance void XuperTvBridge.BridgeForm::.ctor()
		IL_0010: call void [System.Windows.Forms]System.Windows.Forms.Application::Run(class [System.Windows.Forms]System.Windows.Forms.Form)
		IL_0015: ret
	} // end of method Program::Main

} // end of class XuperTvBridge.Program

.class public auto ansi beforefieldinit XuperTvBridge.BridgeForm
	extends [System.Windows.Forms]System.Windows.Forms.Form
{
	// Nested Types
	.class nested private auto ansi beforefieldinit AudioTrackInfo
		extends [mscorlib]System.Object
	{
		// Fields
		.field public int32 SrcAudioIndex
		.field public string IsoLang
		.field public string DisplayName
		.field public int32 Priority

		// Methods
		.method public hidebysig specialname rtspecialname 
			instance void .ctor () cil managed 
		{
			// Method begins at RVA 0x56c3
			// Header size: 1
			// Code size: 7 (0x7)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: call instance void [mscorlib]System.Object::.ctor()
			IL_0006: ret
		} // end of method AudioTrackInfo::.ctor

	} // end of class AudioTrackInfo

	.class nested private auto ansi sealed beforefieldinit '<>c__DisplayClass15'
		extends [mscorlib]System.Object
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Fields
		.field public class [System]System.Net.Sockets.TcpClient client
		.field public class XuperTvBridge.BridgeForm '<>4__this'

		// Methods
		.method public hidebysig specialname rtspecialname 
			instance void .ctor () cil managed 
		{
			// Method begins at RVA 0x2a18
			// Header size: 1
			// Code size: 7 (0x7)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: call instance void [mscorlib]System.Object::.ctor()
			IL_0006: ret
		} // end of method '<>c__DisplayClass15'::.ctor

		.method public hidebysig 
			instance void '<AcceptLoop>b__14' (
				object _
			) cil managed 
		{
			// Method begins at RVA 0x2a20
			// Header size: 1
			// Code size: 18 (0x12)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: ldfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass15'::'<>4__this'
			IL_0006: ldarg.0
			IL_0007: ldfld class [System]System.Net.Sockets.TcpClient XuperTvBridge.BridgeForm/'<>c__DisplayClass15'::client
			IL_000c: call instance void XuperTvBridge.BridgeForm::HandleClient(class [System]System.Net.Sockets.TcpClient)
			IL_0011: ret
		} // end of method '<>c__DisplayClass15'::'<AcceptLoop>b__14'

	} // end of class <>c__DisplayClass15

	.class nested private auto ansi sealed beforefieldinit '<>c__DisplayClass20'
		extends [mscorlib]System.Object
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Fields
		.field public class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> list

		// Methods
		.method public hidebysig specialname rtspecialname 
			instance void .ctor () cil managed 
		{
			// Method begins at RVA 0x3a56
			// Header size: 1
			// Code size: 7 (0x7)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: call instance void [mscorlib]System.Object::.ctor()
			IL_0006: ret
		} // end of method '<>c__DisplayClass20'::.ctor

	} // end of class <>c__DisplayClass20

	.class nested private auto ansi sealed beforefieldinit '<>c__DisplayClass22'
		extends [mscorlib]System.Object
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Fields
		.field public class XuperTvBridge.BridgeForm/'<>c__DisplayClass20' 'CS$<>8__locals21'
		.field public class [mscorlib]System.Collections.Generic.List`1<string> lines
		.field public string[] hints
		.field public class XuperTvBridge.BridgeForm/AudioTrackInfo current
		.field public string curRaw
		.field public string curTitle

		// Methods
		.method public hidebysig specialname rtspecialname 
			instance void .ctor () cil managed 
		{
			// Method begins at RVA 0x3a5e
			// Header size: 1
			// Code size: 7 (0x7)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: call instance void [mscorlib]System.Object::.ctor()
			IL_0006: ret
		} // end of method '<>c__DisplayClass22'::.ctor

		.method public hidebysig 
			instance void '<ProbeAudioTracks>b__1d' () cil managed 
		{
			// Method begins at RVA 0x3aec
			// Header size: 12
			// Code size: 218 (0xda)
			.maxstack 6
			.locals init (
				[0] string,
				[1] string,
				[2] string,
				[3] string,
				[4] int32
			)

			IL_0000: ldarg.0
			IL_0001: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_0006: brtrue.s IL_0009

			IL_0008: ret

			IL_0009: ldarg.0
			IL_000a: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_000f: ldfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::SrcAudioIndex
			IL_0014: ldarg.0
			IL_0015: ldfld string[] XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::hints
			IL_001a: ldlen
			IL_001b: conv.i4
			IL_001c: blt.s IL_0025

			IL_001e: ldstr ""
			IL_0023: br.s IL_003c

			IL_0025: ldarg.0
			IL_0026: ldfld string[] XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::hints
			IL_002b: ldarg.0
			IL_002c: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_0031: ldfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::SrcAudioIndex
			IL_0036: ldelem.ref
			IL_0037: callvirt instance string [mscorlib]System.String::Trim()

			IL_003c: stloc.0
			IL_003d: ldarg.0
			IL_003e: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw
			IL_0043: call bool [mscorlib]System.String::IsNullOrEmpty(string)
			IL_0048: brtrue.s IL_006e

			IL_004a: ldarg.0
			IL_004b: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw
			IL_0050: ldstr "und"
			IL_0055: call bool [mscorlib]System.String::op_Inequality(string, string)
			IL_005a: brfalse.s IL_006e

			IL_005c: ldarg.0
			IL_005d: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw
			IL_0062: ldstr "unk"
			IL_0067: call bool [mscorlib]System.String::op_Inequality(string, string)
			IL_006c: brtrue.s IL_0071

			IL_006e: ldloc.0
			IL_006f: br.s IL_0077

			IL_0071: ldarg.0
			IL_0072: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw

			IL_0077: stloc.1
			IL_0078: ldloc.1
			IL_0079: ldarg.0
			IL_007a: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curTitle
			IL_007f: ldarg.0
			IL_0080: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_0085: ldfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::SrcAudioIndex
			IL_008a: ldc.i4.1
			IL_008b: add
			IL_008c: ldloca.s 2
			IL_008e: ldloca.s 3
			IL_0090: ldloca.s 4
			IL_0092: call void XuperTvBridge.BridgeForm::ClassifyAudioTrack(string, string, int32, string&, string&, int32&)
			IL_0097: ldarg.0
			IL_0098: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_009d: ldloc.2
			IL_009e: stfld string XuperTvBridge.BridgeForm/AudioTrackInfo::IsoLang
			IL_00a3: ldarg.0
			IL_00a4: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_00a9: ldloc.3
			IL_00aa: stfld string XuperTvBridge.BridgeForm/AudioTrackInfo::DisplayName
			IL_00af: ldarg.0
			IL_00b0: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_00b5: ldloc.s 4
			IL_00b7: stfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::Priority
			IL_00bc: ldarg.0
			IL_00bd: ldfld class XuperTvBridge.BridgeForm/'<>c__DisplayClass20' XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::'CS$<>8__locals21'
			IL_00c2: ldfld class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm/'<>c__DisplayClass20'::list
			IL_00c7: ldarg.0
			IL_00c8: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_00cd: callvirt instance void class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::Add(!0)
			IL_00d2: ldarg.0
			IL_00d3: ldnull
			IL_00d4: stfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_00d9: ret
		} // end of method '<>c__DisplayClass22'::'<ProbeAudioTracks>b__1d'

	} // end of class <>c__DisplayClass22

	.class nested private auto ansi sealed beforefieldinit '<>c__DisplayClass25'
		extends [mscorlib]System.Object
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Fields
		.field public class XuperTvBridge.BridgeForm/'<>c__DisplayClass22' 'CS$<>8__locals23'
		.field public class XuperTvBridge.BridgeForm/'<>c__DisplayClass20' 'CS$<>8__locals21'
		.field public class [mscorlib]System.Threading.ManualResetEvent errDone

		// Methods
		.method public hidebysig specialname rtspecialname 
			instance void .ctor () cil managed 
		{
			// Method begins at RVA 0x3a66
			// Header size: 1
			// Code size: 7 (0x7)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: call instance void [mscorlib]System.Object::.ctor()
			IL_0006: ret
		} // end of method '<>c__DisplayClass25'::.ctor

		.method public hidebysig 
			instance void '<ProbeAudioTracks>b__1c' (
				object s,
				class [System]System.Diagnostics.DataReceivedEventArgs ev
			) cil managed 
		{
			// Method begins at RVA 0x3a70
			// Header size: 12
			// Code size: 83 (0x53)
			.maxstack 2
			.locals init (
				[0] bool,
				[1] class [mscorlib]System.Collections.Generic.List`1<string>
			)

			IL_0000: ldarg.2
			IL_0001: callvirt instance string [System]System.Diagnostics.DataReceivedEventArgs::get_Data()
			IL_0006: brtrue.s IL_001a
			.try
			{
				IL_0008: ldarg.0
				IL_0009: ldfld class [mscorlib]System.Threading.ManualResetEvent XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::errDone
				IL_000e: callvirt instance bool [mscorlib]System.Threading.EventWaitHandle::Set()
				IL_0013: pop
				IL_0014: leave.s IL_0019
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_0016: pop
				IL_0017: leave.s IL_0019
			} // end handler

			IL_0019: ret

			IL_001a: ldc.i4.0
			IL_001b: stloc.0
			.try
			{
				IL_001c: ldarg.0
				IL_001d: ldfld class XuperTvBridge.BridgeForm/'<>c__DisplayClass22' XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::'CS$<>8__locals23'
				IL_0022: ldfld class [mscorlib]System.Collections.Generic.List`1<string> XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::lines
				IL_0027: dup
				IL_0028: stloc.1
				IL_0029: ldloca.s 0
				IL_002b: call void [mscorlib]System.Threading.Monitor::Enter(object, bool&)
				IL_0030: ldarg.0
				IL_0031: ldfld class XuperTvBridge.BridgeForm/'<>c__DisplayClass22' XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::'CS$<>8__locals23'
				IL_0036: ldfld class [mscorlib]System.Collections.Generic.List`1<string> XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::lines
				IL_003b: ldarg.2
				IL_003c: callvirt instance string [System]System.Diagnostics.DataReceivedEventArgs::get_Data()
				IL_0041: callvirt instance void class [mscorlib]System.Collections.Generic.List`1<string>::Add(!0)
				IL_0046: leave.s IL_0052
			} // end .try
			finally
			{
				IL_0048: ldloc.0
				IL_0049: brfalse.s IL_0051

				IL_004b: ldloc.1
				IL_004c: call void [mscorlib]System.Threading.Monitor::Exit(object)

				IL_0051: endfinally
			} // end handler

			IL_0052: ret
		} // end of method '<>c__DisplayClass25'::'<ProbeAudioTracks>b__1c'

	} // end of class <>c__DisplayClass25

	.class nested private auto ansi sealed beforefieldinit '<>c__DisplayClass2d'
		extends [mscorlib]System.Object
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Fields
		.field public class [System]System.Diagnostics.Process proc
		.field public class [mscorlib]System.IO.StreamWriter ffLog
		.field public class XuperTvBridge.BridgeForm '<>4__this'

		// Methods
		.method public hidebysig specialname rtspecialname 
			instance void .ctor () cil managed 
		{
			// Method begins at RVA 0x4160
			// Header size: 1
			// Code size: 7 (0x7)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: call instance void [mscorlib]System.Object::.ctor()
			IL_0006: ret
		} // end of method '<>c__DisplayClass2d'::.ctor

		.method public hidebysig 
			instance void '<LaunchTranscode>b__2b' (
				object s,
				class [System]System.Diagnostics.DataReceivedEventArgs ev
			) cil managed 
		{
			// Method begins at RVA 0x4168
			// Header size: 12
			// Code size: 127 (0x7f)
			.maxstack 3

			IL_0000: ldarg.2
			IL_0001: callvirt instance string [System]System.Diagnostics.DataReceivedEventArgs::get_Data()
			IL_0006: brtrue.s IL_0009

			IL_0008: ret

			IL_0009: ldarg.0
			IL_000a: ldfld class [mscorlib]System.IO.StreamWriter XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::ffLog
			IL_000f: brfalse.s IL_0027
			.try
			{
				IL_0011: ldarg.0
				IL_0012: ldfld class [mscorlib]System.IO.StreamWriter XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::ffLog
				IL_0017: ldarg.2
				IL_0018: callvirt instance string [System]System.Diagnostics.DataReceivedEventArgs::get_Data()
				IL_001d: callvirt instance void [mscorlib]System.IO.TextWriter::WriteLine(string)
				IL_0022: leave.s IL_0027
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_0024: pop
				IL_0025: leave.s IL_0027
			} // end handler

			IL_0027: ldarg.2
			IL_0028: callvirt instance string [System]System.Diagnostics.DataReceivedEventArgs::get_Data()
			IL_002d: ldstr "Error"
			IL_0032: ldc.i4.5
			IL_0033: callvirt instance int32 [mscorlib]System.String::IndexOf(string, valuetype [mscorlib]System.StringComparison)
			IL_0038: ldc.i4.0
			IL_0039: bge.s IL_0063

			IL_003b: ldarg.2
			IL_003c: callvirt instance string [System]System.Diagnostics.DataReceivedEventArgs::get_Data()
			IL_0041: ldstr "Invalid"
			IL_0046: ldc.i4.5
			IL_0047: callvirt instance int32 [mscorlib]System.String::IndexOf(string, valuetype [mscorlib]System.StringComparison)
			IL_004c: ldc.i4.0
			IL_004d: bge.s IL_0063

			IL_004f: ldarg.2
			IL_0050: callvirt instance string [System]System.Diagnostics.DataReceivedEventArgs::get_Data()
			IL_0055: ldstr "failed"
			IL_005a: ldc.i4.5
			IL_005b: callvirt instance int32 [mscorlib]System.String::IndexOf(string, valuetype [mscorlib]System.StringComparison)
			IL_0060: ldc.i4.0
			IL_0061: blt.s IL_007e

			IL_0063: ldarg.0
			IL_0064: ldfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::'<>4__this'
			IL_0069: ldstr "[ffmpeg] "
			IL_006e: ldarg.2
			IL_006f: callvirt instance string [System]System.Diagnostics.DataReceivedEventArgs::get_Data()
			IL_0074: call string [mscorlib]System.String::Concat(string, string)
			IL_0079: call instance void XuperTvBridge.BridgeForm::Log(string)

			IL_007e: ret
		} // end of method '<>c__DisplayClass2d'::'<LaunchTranscode>b__2b'

		.method public hidebysig 
			instance void '<LaunchTranscode>b__2c' (
				object s,
				class [mscorlib]System.EventArgs ev
			) cil managed 
		{
			// Method begins at RVA 0x4204
			// Header size: 12
			// Code size: 73 (0x49)
			.maxstack 2

			IL_0000: ldarg.0
			IL_0001: ldfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::'<>4__this'
			IL_0006: ldc.i4.1
			IL_0007: volatile.
			IL_0009: stfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::activeExited
			.try
			{
				IL_000e: ldarg.0
				IL_000f: ldfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::'<>4__this'
				IL_0014: ldarg.0
				IL_0015: ldfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::proc
				IL_001a: callvirt instance int32 [System]System.Diagnostics.Process::get_ExitCode()
				IL_001f: stfld int32 XuperTvBridge.BridgeForm::activeExitCode
				IL_0024: leave.s IL_0029
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_0026: pop
				IL_0027: leave.s IL_0029
			} // end handler

			IL_0029: ldarg.0
			IL_002a: ldfld class [mscorlib]System.IO.StreamWriter XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::ffLog
			IL_002f: brfalse.s IL_0048
			.try
			{
				IL_0031: ldarg.0
				IL_0032: ldfld class [mscorlib]System.IO.StreamWriter XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::ffLog
				IL_0037: callvirt instance void [mscorlib]System.IO.TextWriter::Dispose()
				IL_003c: leave.s IL_0041
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_003e: pop
				IL_003f: leave.s IL_0041
			} // end handler

			IL_0041: ldarg.0
			IL_0042: ldnull
			IL_0043: stfld class [mscorlib]System.IO.StreamWriter XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::ffLog

			IL_0048: ret
		} // end of method '<>c__DisplayClass2d'::'<LaunchTranscode>b__2c'

	} // end of class <>c__DisplayClass2d

	.class nested private auto ansi sealed beforefieldinit '<>c__DisplayClass33'
		extends [mscorlib]System.Object
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Fields
		.field public string dirToClean

		// Methods
		.method public hidebysig specialname rtspecialname 
			instance void .ctor () cil managed 
		{
			// Method begins at RVA 0x4b48
			// Header size: 1
			// Code size: 7 (0x7)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: call instance void [mscorlib]System.Object::.ctor()
			IL_0006: ret
		} // end of method '<>c__DisplayClass33'::.ctor

		.method public hidebysig 
			instance void '<KillActiveStream>b__31' (
				object _
			) cil managed 
		{
			// Method begins at RVA 0x4b50
			// Header size: 12
			// Code size: 41 (0x29)
			.maxstack 2

			IL_0000: ldc.i4 250
			IL_0005: call void [mscorlib]System.Threading.Thread::Sleep(int32)
			.try
			{
				IL_000a: ldarg.0
				IL_000b: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass33'::dirToClean
				IL_0010: call bool [mscorlib]System.IO.Directory::Exists(string)
				IL_0015: brfalse.s IL_0023

				IL_0017: ldarg.0
				IL_0018: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass33'::dirToClean
				IL_001d: ldc.i4.1
				IL_001e: call void [mscorlib]System.IO.Directory::Delete(string, bool)

				IL_0023: leave.s IL_0028
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_0025: pop
				IL_0026: leave.s IL_0028
			} // end handler

			IL_0028: ret
		} // end of method '<>c__DisplayClass33'::'<KillActiveStream>b__31'

	} // end of class <>c__DisplayClass33

	.class nested private auto ansi sealed beforefieldinit '<>c__DisplayClass39'
		extends [mscorlib]System.Object
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Fields
		.field public class XuperTvBridge.BridgeForm '<>4__this'
		.field public string text

		// Methods
		.method public hidebysig specialname rtspecialname 
			instance void .ctor () cil managed 
		{
			// Method begins at RVA 0x54e0
			// Header size: 1
			// Code size: 7 (0x7)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: call instance void [mscorlib]System.Object::.ctor()
			IL_0006: ret
		} // end of method '<>c__DisplayClass39'::.ctor

		.method public hidebysig 
			instance void '<SetStreamLabel>b__37' () cil managed 
		{
			// Method begins at RVA 0x54e8
			// Header size: 1
			// Code size: 23 (0x17)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: ldfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass39'::'<>4__this'
			IL_0006: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStream
			IL_000b: ldarg.0
			IL_000c: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass39'::text
			IL_0011: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
			IL_0016: ret
		} // end of method '<>c__DisplayClass39'::'<SetStreamLabel>b__37'

	} // end of class <>c__DisplayClass39

	.class nested private auto ansi sealed beforefieldinit '<>c__DisplayClass3d'
		extends [mscorlib]System.Object
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Fields
		.field public string line
		.field public class XuperTvBridge.BridgeForm '<>4__this'

		// Methods
		.method public hidebysig specialname rtspecialname 
			instance void .ctor () cil managed 
		{
			// Method begins at RVA 0x5555
			// Header size: 1
			// Code size: 7 (0x7)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: call instance void [mscorlib]System.Object::.ctor()
			IL_0006: ret
		} // end of method '<>c__DisplayClass3d'::.ctor

		.method public hidebysig 
			instance void '<Log>b__3b' () cil managed 
		{
			// Method begins at RVA 0x555d
			// Header size: 1
			// Code size: 18 (0x12)
			.maxstack 8

			IL_0000: ldarg.0
			IL_0001: ldfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass3d'::'<>4__this'
			IL_0006: ldarg.0
			IL_0007: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass3d'::line
			IL_000c: call instance void XuperTvBridge.BridgeForm::AppendLog(string)
			IL_0011: ret
		} // end of method '<>c__DisplayClass3d'::'<Log>b__3b'

	} // end of class <>c__DisplayClass3d


	// Fields
	.field private static literal int32 DefaultPort = int32(8787)
	.field private class [System.Windows.Forms]System.Windows.Forms.Label lblStatus
	.field private class [System.Windows.Forms]System.Windows.Forms.Label lblIpPort
	.field private class [System.Windows.Forms]System.Windows.Forms.Label lblEncoder
	.field private class [System.Windows.Forms]System.Windows.Forms.Label lblStream
	.field private class [System.Windows.Forms]System.Windows.Forms.Button btnToggle
	.field private class [System.Windows.Forms]System.Windows.Forms.Button btnFirewall
	.field private class [System.Windows.Forms]System.Windows.Forms.Button btnStopStream
	.field private class [System.Windows.Forms]System.Windows.Forms.TextBox txtLog
	.field private class [System]System.Net.Sockets.TcpListener listener
	.field private bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) running
	.field private class [mscorlib]System.Threading.Thread acceptThread
	.field private string ffmpegPath
	.field private string encoderName
	.field private string localIp
	.field private initonly object procLock
	.field private class [System]System.Diagnostics.Process activeFfmpeg
	.field private string activeSid
	.field private string activeDir
	.field private string activeTitle
	.field private bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) activeExited
	.field private int32 activeExitCode
	.field private class [mscorlib]System.Collections.Generic.Dictionary`2<string, string> activeAudioNames
	.field private static initonly valuetype [System.Drawing]System.Drawing.Color BgDark
	.field private static initonly valuetype [System.Drawing]System.Drawing.Color CardBg
	.field private static initonly valuetype [System.Drawing]System.Drawing.Color InputBg
	.field private static initonly valuetype [System.Drawing]System.Drawing.Color AccentBlue
	.field private static initonly valuetype [System.Drawing]System.Drawing.Color SuccessGreen
	.field private static initonly valuetype [System.Drawing]System.Drawing.Color WarnGold
	.field private static initonly valuetype [System.Drawing]System.Drawing.Color ErrorRed
	.field private static initonly valuetype [System.Drawing]System.Drawing.Color TextLight
	.field private static initonly valuetype [System.Drawing]System.Drawing.Color TextMuted
	.field private static class [mscorlib]System.Comparison`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> 'CS$<>9__CachedAnonymousMethodDelegate1f'
	.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
		01 00 00 00
	)

	// Methods
	.method public hidebysig specialname rtspecialname 
		instance void .ctor () cil managed 
	{
		// Method begins at RVA 0x2078
		// Header size: 12
		// Code size: 118 (0x76)
		.maxstack 3
		.locals init (
			[0] class [mscorlib]System.EventHandler,
			[1] class [System.Windows.Forms]System.Windows.Forms.FormClosingEventHandler
		)

		IL_0000: ldnull
		IL_0001: stloc.0
		IL_0002: ldnull
		IL_0003: stloc.1
		IL_0004: ldarg.0
		IL_0005: ldstr "libx264"
		IL_000a: stfld string XuperTvBridge.BridgeForm::encoderName
		IL_000f: ldarg.0
		IL_0010: ldstr "127.0.0.1"
		IL_0015: stfld string XuperTvBridge.BridgeForm::localIp
		IL_001a: ldarg.0
		IL_001b: newobj instance void [mscorlib]System.Object::.ctor()
		IL_0020: stfld object XuperTvBridge.BridgeForm::procLock
		IL_0025: ldarg.0
		IL_0026: ldstr ""
		IL_002b: stfld string XuperTvBridge.BridgeForm::activeTitle
		IL_0030: ldarg.0
		IL_0031: newobj instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::.ctor()
		IL_0036: stfld class [mscorlib]System.Collections.Generic.Dictionary`2<string, string> XuperTvBridge.BridgeForm::activeAudioNames
		IL_003b: ldarg.0
		IL_003c: call instance void [System.Windows.Forms]System.Windows.Forms.Form::.ctor()
		IL_0041: ldarg.0
		IL_0042: call instance void XuperTvBridge.BridgeForm::InitializeUi()
		IL_0047: ldarg.0
		IL_0048: ldloc.0
		IL_0049: brtrue.s IL_0058

		IL_004b: ldarg.0
		IL_004c: ldftn instance void XuperTvBridge.BridgeForm::'<.ctor>b__0'(object, class [mscorlib]System.EventArgs)
		IL_0052: newobj instance void [mscorlib]System.EventHandler::.ctor(object, native int)
		IL_0057: stloc.0

		IL_0058: ldloc.0
		IL_0059: call instance void [System.Windows.Forms]System.Windows.Forms.Form::add_Load(class [mscorlib]System.EventHandler)
		IL_005e: ldarg.0
		IL_005f: ldloc.1
		IL_0060: brtrue.s IL_006f

		IL_0062: ldarg.0
		IL_0063: ldftn instance void XuperTvBridge.BridgeForm::'<.ctor>b__1'(object, class [System.Windows.Forms]System.Windows.Forms.FormClosingEventArgs)
		IL_0069: newobj instance void [System.Windows.Forms]System.Windows.Forms.FormClosingEventHandler::.ctor(object, native int)
		IL_006e: stloc.1

		IL_006f: ldloc.1
		IL_0070: call instance void [System.Windows.Forms]System.Windows.Forms.Form::add_FormClosing(class [System.Windows.Forms]System.Windows.Forms.FormClosingEventHandler)
		IL_0075: ret
	} // end of method BridgeForm::.ctor

	.method private hidebysig 
		instance void InitializeUi () cil managed 
	{
		// Method begins at RVA 0x2128
		// Header size: 12
		// Code size: 1236 (0x4d4)
		.maxstack 8
		.locals init (
			[0] class [System.Windows.Forms]System.Windows.Forms.Panel,
			[1] class [System.Windows.Forms]System.Windows.Forms.Panel,
			[2] class [System.Windows.Forms]System.Windows.Forms.Panel,
			[3] class [System.Windows.Forms]System.Windows.Forms.Panel,
			[4] class [System.Windows.Forms]System.Windows.Forms.Label,
			[5] class [System.Windows.Forms]System.Windows.Forms.Label,
			[6] class [System.Windows.Forms]System.Windows.Forms.Panel,
			[7] class [System.Windows.Forms]System.Windows.Forms.Label,
			[8] class [System.Windows.Forms]System.Windows.Forms.Label,
			[9] class [System.Windows.Forms]System.Windows.Forms.Label,
			[10] class [System.Windows.Forms]System.Windows.Forms.Label,
			[11] class [System.Windows.Forms]System.Windows.Forms.TextBox
		)

		IL_0000: ldarg.0
		IL_0001: ldstr "XuperTV · Puente PC (HEVC → H.264) · v49 Edición Manguangua"
		IL_0006: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_000b: ldarg.0
		IL_000c: ldc.i4 640
		IL_0011: ldc.i4 520
		IL_0016: newobj instance void [System.Drawing]System.Drawing.Size::.ctor(int32, int32)
		IL_001b: call instance void [System.Windows.Forms]System.Windows.Forms.Form::set_Size(valuetype [System.Drawing]System.Drawing.Size)
		IL_0020: ldarg.0
		IL_0021: ldc.i4.1
		IL_0022: call instance void [System.Windows.Forms]System.Windows.Forms.Form::set_StartPosition(valuetype [System.Windows.Forms]System.Windows.Forms.FormStartPosition)
		IL_0027: ldarg.0
		IL_0028: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::BgDark
		IL_002d: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_BackColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0032: ldarg.0
		IL_0033: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::TextLight
		IL_0038: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_003d: ldarg.0
		IL_003e: ldstr "Segoe UI"
		IL_0043: ldc.r4 9.5
		IL_0048: newobj instance void [System.Drawing]System.Drawing.Font::.ctor(string, float32)
		IL_004d: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Font(class [System.Drawing]System.Drawing.Font)
		IL_0052: ldarg.0
		IL_0053: ldc.i4.1
		IL_0054: call instance void [System.Windows.Forms]System.Windows.Forms.Form::set_FormBorderStyle(valuetype [System.Windows.Forms]System.Windows.Forms.FormBorderStyle)
		IL_0059: ldarg.0
		IL_005a: ldc.i4.0
		IL_005b: call instance void [System.Windows.Forms]System.Windows.Forms.Form::set_MaximizeBox(bool)
		IL_0060: newobj instance void [System.Windows.Forms]System.Windows.Forms.Panel::.ctor()
		IL_0065: stloc.2
		IL_0066: ldloc.2
		IL_0067: ldc.i4.1
		IL_0068: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Dock(valuetype [System.Windows.Forms]System.Windows.Forms.DockStyle)
		IL_006d: ldloc.2
		IL_006e: ldc.i4.s 72
		IL_0070: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Height(int32)
		IL_0075: ldloc.2
		IL_0076: ldc.i4.6
		IL_0077: ldc.i4.s 11
		IL_0079: ldc.i4.s 24
		IL_007b: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_0080: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_BackColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0085: ldloc.2
		IL_0086: stloc.0
		IL_0087: ldloc.0
		IL_0088: callvirt instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_008d: newobj instance void [System.Windows.Forms]System.Windows.Forms.Panel::.ctor()
		IL_0092: stloc.3
		IL_0093: ldloc.3
		IL_0094: ldc.i4.2
		IL_0095: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Dock(valuetype [System.Windows.Forms]System.Windows.Forms.DockStyle)
		IL_009a: ldloc.3
		IL_009b: ldc.i4.2
		IL_009c: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Height(int32)
		IL_00a1: ldloc.3
		IL_00a2: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::AccentBlue
		IL_00a7: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_BackColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_00ac: ldloc.3
		IL_00ad: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_00b2: ldloc.0
		IL_00b3: callvirt instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_00b8: newobj instance void [System.Windows.Forms]System.Windows.Forms.Label::.ctor()
		IL_00bd: stloc.s 4
		IL_00bf: ldloc.s 4
		IL_00c1: ldstr "XuperTV  ·  Puente PC para Películas y Series HEVC"
		IL_00c6: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_00cb: ldloc.s 4
		IL_00cd: ldstr "Segoe UI"
		IL_00d2: ldc.r4 13.5
		IL_00d7: ldc.i4.1
		IL_00d8: newobj instance void [System.Drawing]System.Drawing.Font::.ctor(string, float32, valuetype [System.Drawing]System.Drawing.FontStyle)
		IL_00dd: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Font(class [System.Drawing]System.Drawing.Font)
		IL_00e2: ldloc.s 4
		IL_00e4: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::TextLight
		IL_00e9: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_00ee: ldloc.s 4
		IL_00f0: ldc.i4.s 20
		IL_00f2: ldc.i4.s 11
		IL_00f4: newobj instance void [System.Drawing]System.Drawing.Point::.ctor(int32, int32)
		IL_00f9: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Location(valuetype [System.Drawing]System.Drawing.Point)
		IL_00fe: ldloc.s 4
		IL_0100: ldc.i4.1
		IL_0101: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_AutoSize(bool)
		IL_0106: ldloc.s 4
		IL_0108: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_010d: ldloc.0
		IL_010e: callvirt instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_0113: newobj instance void [System.Windows.Forms]System.Windows.Forms.Label::.ctor()
		IL_0118: stloc.s 5
		IL_011a: ldloc.s 5
		IL_011c: ldstr "Edición Manguangua (by wastrike)  ·  Convierte H.265 a H.264 al vuelo para tu Roku"
		IL_0121: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_0126: ldloc.s 5
		IL_0128: ldstr "Segoe UI"
		IL_012d: ldc.r4 9.2
		IL_0132: newobj instance void [System.Drawing]System.Drawing.Font::.ctor(string, float32)
		IL_0137: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Font(class [System.Drawing]System.Drawing.Font)
		IL_013c: ldloc.s 5
		IL_013e: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::AccentBlue
		IL_0143: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0148: ldloc.s 5
		IL_014a: ldc.i4.s 22
		IL_014c: ldc.i4.s 40
		IL_014e: newobj instance void [System.Drawing]System.Drawing.Point::.ctor(int32, int32)
		IL_0153: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Location(valuetype [System.Drawing]System.Drawing.Point)
		IL_0158: ldloc.s 5
		IL_015a: ldc.i4.1
		IL_015b: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_AutoSize(bool)
		IL_0160: ldloc.s 5
		IL_0162: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_0167: ldarg.0
		IL_0168: call instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_016d: ldloc.0
		IL_016e: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_0173: newobj instance void [System.Windows.Forms]System.Windows.Forms.Panel::.ctor()
		IL_0178: stloc.s 6
		IL_017a: ldloc.s 6
		IL_017c: ldc.i4.s 20
		IL_017e: ldc.i4.s 88
		IL_0180: newobj instance void [System.Drawing]System.Drawing.Point::.ctor(int32, int32)
		IL_0185: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Location(valuetype [System.Drawing]System.Drawing.Point)
		IL_018a: ldloc.s 6
		IL_018c: ldc.i4 584
		IL_0191: ldc.i4 152
		IL_0196: newobj instance void [System.Drawing]System.Drawing.Size::.ctor(int32, int32)
		IL_019b: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Size(valuetype [System.Drawing]System.Drawing.Size)
		IL_01a0: ldloc.s 6
		IL_01a2: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::CardBg
		IL_01a7: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_BackColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_01ac: ldloc.s 6
		IL_01ae: stloc.1
		IL_01af: ldarg.0
		IL_01b0: newobj instance void [System.Windows.Forms]System.Windows.Forms.Label::.ctor()
		IL_01b5: stloc.s 7
		IL_01b7: ldloc.s 7
		IL_01b9: ldstr "Iniciando puente..."
		IL_01be: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_01c3: ldloc.s 7
		IL_01c5: ldstr "Segoe UI"
		IL_01ca: ldc.r4 11
		IL_01cf: ldc.i4.1
		IL_01d0: newobj instance void [System.Drawing]System.Drawing.Font::.ctor(string, float32, valuetype [System.Drawing]System.Drawing.FontStyle)
		IL_01d5: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Font(class [System.Drawing]System.Drawing.Font)
		IL_01da: ldloc.s 7
		IL_01dc: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::WarnGold
		IL_01e1: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_01e6: ldloc.s 7
		IL_01e8: ldc.i4.s 16
		IL_01ea: ldc.i4.s 14
		IL_01ec: newobj instance void [System.Drawing]System.Drawing.Point::.ctor(int32, int32)
		IL_01f1: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Location(valuetype [System.Drawing]System.Drawing.Point)
		IL_01f6: ldloc.s 7
		IL_01f8: ldc.i4 550
		IL_01fd: ldc.i4.s 26
		IL_01ff: newobj instance void [System.Drawing]System.Drawing.Size::.ctor(int32, int32)
		IL_0204: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Size(valuetype [System.Drawing]System.Drawing.Size)
		IL_0209: ldloc.s 7
		IL_020b: stfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
		IL_0210: ldarg.0
		IL_0211: newobj instance void [System.Windows.Forms]System.Windows.Forms.Label::.ctor()
		IL_0216: stloc.s 8
		IL_0218: ldloc.s 8
		IL_021a: ldstr "Dirección para el Roku: detectando..."
		IL_021f: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_0224: ldloc.s 8
		IL_0226: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::TextLight
		IL_022b: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0230: ldloc.s 8
		IL_0232: ldc.i4.s 16
		IL_0234: ldc.i4.s 46
		IL_0236: newobj instance void [System.Drawing]System.Drawing.Point::.ctor(int32, int32)
		IL_023b: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Location(valuetype [System.Drawing]System.Drawing.Point)
		IL_0240: ldloc.s 8
		IL_0242: ldc.i4 550
		IL_0247: ldc.i4.s 22
		IL_0249: newobj instance void [System.Drawing]System.Drawing.Size::.ctor(int32, int32)
		IL_024e: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Size(valuetype [System.Drawing]System.Drawing.Size)
		IL_0253: ldloc.s 8
		IL_0255: stfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblIpPort
		IL_025a: ldarg.0
		IL_025b: newobj instance void [System.Windows.Forms]System.Windows.Forms.Label::.ctor()
		IL_0260: stloc.s 9
		IL_0262: ldloc.s 9
		IL_0264: ldstr "Codificador FFmpeg: detectando..."
		IL_0269: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_026e: ldloc.s 9
		IL_0270: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::TextMuted
		IL_0275: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_027a: ldloc.s 9
		IL_027c: ldc.i4.s 16
		IL_027e: ldc.i4.s 72
		IL_0280: newobj instance void [System.Drawing]System.Drawing.Point::.ctor(int32, int32)
		IL_0285: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Location(valuetype [System.Drawing]System.Drawing.Point)
		IL_028a: ldloc.s 9
		IL_028c: ldc.i4 550
		IL_0291: ldc.i4.s 22
		IL_0293: newobj instance void [System.Drawing]System.Drawing.Size::.ctor(int32, int32)
		IL_0298: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Size(valuetype [System.Drawing]System.Drawing.Size)
		IL_029d: ldloc.s 9
		IL_029f: stfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblEncoder
		IL_02a4: ldarg.0
		IL_02a5: newobj instance void [System.Windows.Forms]System.Windows.Forms.Label::.ctor()
		IL_02aa: stloc.s 10
		IL_02ac: ldloc.s 10
		IL_02ae: ldstr "Transmisión activa: en espera de conexión desde el Roku"
		IL_02b3: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_02b8: ldloc.s 10
		IL_02ba: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::TextMuted
		IL_02bf: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_02c4: ldloc.s 10
		IL_02c6: ldc.i4.s 16
		IL_02c8: ldc.i4.s 98
		IL_02ca: newobj instance void [System.Drawing]System.Drawing.Point::.ctor(int32, int32)
		IL_02cf: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Location(valuetype [System.Drawing]System.Drawing.Point)
		IL_02d4: ldloc.s 10
		IL_02d6: ldc.i4 550
		IL_02db: ldc.i4.s 22
		IL_02dd: newobj instance void [System.Drawing]System.Drawing.Size::.ctor(int32, int32)
		IL_02e2: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Size(valuetype [System.Drawing]System.Drawing.Size)
		IL_02e7: ldloc.s 10
		IL_02e9: stfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStream
		IL_02ee: ldloc.1
		IL_02ef: callvirt instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_02f4: ldarg.0
		IL_02f5: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
		IL_02fa: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_02ff: ldloc.1
		IL_0300: callvirt instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_0305: ldarg.0
		IL_0306: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblIpPort
		IL_030b: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_0310: ldloc.1
		IL_0311: callvirt instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_0316: ldarg.0
		IL_0317: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblEncoder
		IL_031c: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_0321: ldloc.1
		IL_0322: callvirt instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_0327: ldarg.0
		IL_0328: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStream
		IL_032d: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_0332: ldarg.0
		IL_0333: call instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_0338: ldloc.1
		IL_0339: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_033e: ldarg.0
		IL_033f: ldarg.0
		IL_0340: ldstr "Detener Puente"
		IL_0345: ldc.i4.s 20
		IL_0347: ldc.i4 252
		IL_034c: ldc.i4 165
		IL_0351: ldc.i4.s 36
		IL_0353: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::AccentBlue
		IL_0358: call instance class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::MakeBtn(string, int32, int32, int32, int32, valuetype [System.Drawing]System.Drawing.Color)
		IL_035d: stfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnToggle
		IL_0362: ldarg.0
		IL_0363: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnToggle
		IL_0368: ldarg.0
		IL_0369: ldftn instance void XuperTvBridge.BridgeForm::'<InitializeUi>b__e'(object, class [mscorlib]System.EventArgs)
		IL_036f: newobj instance void [mscorlib]System.EventHandler::.ctor(object, native int)
		IL_0374: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::add_Click(class [mscorlib]System.EventHandler)
		IL_0379: ldarg.0
		IL_037a: call instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_037f: ldarg.0
		IL_0380: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnToggle
		IL_0385: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_038a: ldarg.0
		IL_038b: ldarg.0
		IL_038c: ldstr "Cortar video actual"
		IL_0391: ldc.i4 196
		IL_0396: ldc.i4 252
		IL_039b: ldc.i4 165
		IL_03a0: ldc.i4.s 36
		IL_03a2: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::InputBg
		IL_03a7: call instance class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::MakeBtn(string, int32, int32, int32, int32, valuetype [System.Drawing]System.Drawing.Color)
		IL_03ac: stfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnStopStream
		IL_03b1: ldarg.0
		IL_03b2: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnStopStream
		IL_03b7: ldarg.0
		IL_03b8: ldftn instance void XuperTvBridge.BridgeForm::'<InitializeUi>b__f'(object, class [mscorlib]System.EventArgs)
		IL_03be: newobj instance void [mscorlib]System.EventHandler::.ctor(object, native int)
		IL_03c3: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::add_Click(class [mscorlib]System.EventHandler)
		IL_03c8: ldarg.0
		IL_03c9: call instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_03ce: ldarg.0
		IL_03cf: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnStopStream
		IL_03d4: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_03d9: ldarg.0
		IL_03da: ldarg.0
		IL_03db: ldstr "Abrir puerto 8787 (Firewall)"
		IL_03e0: ldc.i4 372
		IL_03e5: ldc.i4 252
		IL_03ea: ldc.i4 232
		IL_03ef: ldc.i4.s 36
		IL_03f1: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::InputBg
		IL_03f6: call instance class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::MakeBtn(string, int32, int32, int32, int32, valuetype [System.Drawing]System.Drawing.Color)
		IL_03fb: stfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnFirewall
		IL_0400: ldarg.0
		IL_0401: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnFirewall
		IL_0406: ldarg.0
		IL_0407: ldftn instance void XuperTvBridge.BridgeForm::BtnFirewall_Click(object, class [mscorlib]System.EventArgs)
		IL_040d: newobj instance void [mscorlib]System.EventHandler::.ctor(object, native int)
		IL_0412: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::add_Click(class [mscorlib]System.EventHandler)
		IL_0417: ldarg.0
		IL_0418: call instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_041d: ldarg.0
		IL_041e: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnFirewall
		IL_0423: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_0428: ldarg.0
		IL_0429: newobj instance void [System.Windows.Forms]System.Windows.Forms.TextBox::.ctor()
		IL_042e: stloc.s 11
		IL_0430: ldloc.s 11
		IL_0432: ldc.i4.s 20
		IL_0434: ldc.i4 300
		IL_0439: newobj instance void [System.Drawing]System.Drawing.Point::.ctor(int32, int32)
		IL_043e: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Location(valuetype [System.Drawing]System.Drawing.Point)
		IL_0443: ldloc.s 11
		IL_0445: ldc.i4 584
		IL_044a: ldc.i4 166
		IL_044f: newobj instance void [System.Drawing]System.Drawing.Size::.ctor(int32, int32)
		IL_0454: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Size(valuetype [System.Drawing]System.Drawing.Size)
		IL_0459: ldloc.s 11
		IL_045b: ldc.i4.1
		IL_045c: callvirt instance void [System.Windows.Forms]System.Windows.Forms.TextBoxBase::set_Multiline(bool)
		IL_0461: ldloc.s 11
		IL_0463: ldc.i4.1
		IL_0464: callvirt instance void [System.Windows.Forms]System.Windows.Forms.TextBoxBase::set_ReadOnly(bool)
		IL_0469: ldloc.s 11
		IL_046b: ldc.i4.2
		IL_046c: callvirt instance void [System.Windows.Forms]System.Windows.Forms.TextBox::set_ScrollBars(valuetype [System.Windows.Forms]System.Windows.Forms.ScrollBars)
		IL_0471: ldloc.s 11
		IL_0473: ldc.i4.6
		IL_0474: ldc.i4.s 10
		IL_0476: ldc.i4.s 20
		IL_0478: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_047d: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_BackColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0482: ldloc.s 11
		IL_0484: ldc.i4 203
		IL_0489: ldc.i4 213
		IL_048e: ldc.i4 225
		IL_0493: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_0498: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_049d: ldloc.s 11
		IL_049f: ldc.i4.1
		IL_04a0: callvirt instance void [System.Windows.Forms]System.Windows.Forms.TextBoxBase::set_BorderStyle(valuetype [System.Windows.Forms]System.Windows.Forms.BorderStyle)
		IL_04a5: ldloc.s 11
		IL_04a7: ldstr "Consolas"
		IL_04ac: ldc.r4 8.8
		IL_04b1: newobj instance void [System.Drawing]System.Drawing.Font::.ctor(string, float32)
		IL_04b6: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Font(class [System.Drawing]System.Drawing.Font)
		IL_04bb: ldloc.s 11
		IL_04bd: stfld class [System.Windows.Forms]System.Windows.Forms.TextBox XuperTvBridge.BridgeForm::txtLog
		IL_04c2: ldarg.0
		IL_04c3: call instance class [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection [System.Windows.Forms]System.Windows.Forms.Control::get_Controls()
		IL_04c8: ldarg.0
		IL_04c9: ldfld class [System.Windows.Forms]System.Windows.Forms.TextBox XuperTvBridge.BridgeForm::txtLog
		IL_04ce: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control/ControlCollection::Add(class [System.Windows.Forms]System.Windows.Forms.Control)
		IL_04d3: ret
	} // end of method BridgeForm::InitializeUi

	.method private hidebysig 
		instance class [System.Windows.Forms]System.Windows.Forms.Button MakeBtn (
			string text,
			int32 x,
			int32 y,
			int32 w,
			int32 h,
			valuetype [System.Drawing]System.Drawing.Color bg
		) cil managed 
	{
		// Method begins at RVA 0x2608
		// Header size: 12
		// Code size: 116 (0x74)
		.maxstack 4
		.locals init (
			[0] class [System.Windows.Forms]System.Windows.Forms.Button,
			[1] class [System.Windows.Forms]System.Windows.Forms.Button
		)

		IL_0000: newobj instance void [System.Windows.Forms]System.Windows.Forms.Button::.ctor()
		IL_0005: stloc.1
		IL_0006: ldloc.1
		IL_0007: ldarg.1
		IL_0008: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_000d: ldloc.1
		IL_000e: ldarg.2
		IL_000f: ldarg.3
		IL_0010: newobj instance void [System.Drawing]System.Drawing.Point::.ctor(int32, int32)
		IL_0015: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Location(valuetype [System.Drawing]System.Drawing.Point)
		IL_001a: ldloc.1
		IL_001b: ldarg.s w
		IL_001d: ldarg.s h
		IL_001f: newobj instance void [System.Drawing]System.Drawing.Size::.ctor(int32, int32)
		IL_0024: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Size(valuetype [System.Drawing]System.Drawing.Size)
		IL_0029: ldloc.1
		IL_002a: ldc.i4.0
		IL_002b: callvirt instance void [System.Windows.Forms]System.Windows.Forms.ButtonBase::set_FlatStyle(valuetype [System.Windows.Forms]System.Windows.Forms.FlatStyle)
		IL_0030: ldloc.1
		IL_0031: ldarg.s bg
		IL_0033: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_BackColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0038: ldloc.1
		IL_0039: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::TextLight
		IL_003e: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0043: ldloc.1
		IL_0044: ldstr "Segoe UI"
		IL_0049: ldc.r4 9.3
		IL_004e: ldc.i4.1
		IL_004f: newobj instance void [System.Drawing]System.Drawing.Font::.ctor(string, float32, valuetype [System.Drawing]System.Drawing.FontStyle)
		IL_0054: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Font(class [System.Drawing]System.Drawing.Font)
		IL_0059: ldloc.1
		IL_005a: call class [System.Windows.Forms]System.Windows.Forms.Cursor [System.Windows.Forms]System.Windows.Forms.Cursors::get_Hand()
		IL_005f: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Cursor(class [System.Windows.Forms]System.Windows.Forms.Cursor)
		IL_0064: ldloc.1
		IL_0065: stloc.0
		IL_0066: ldloc.0
		IL_0067: callvirt instance class [System.Windows.Forms]System.Windows.Forms.FlatButtonAppearance [System.Windows.Forms]System.Windows.Forms.ButtonBase::get_FlatAppearance()
		IL_006c: ldc.i4.0
		IL_006d: callvirt instance void [System.Windows.Forms]System.Windows.Forms.FlatButtonAppearance::set_BorderSize(int32)
		IL_0072: ldloc.0
		IL_0073: ret
	} // end of method BridgeForm::MakeBtn

	.method private hidebysig 
		instance void BeginSetup () cil managed 
	{
		// Method begins at RVA 0x27b1
		// Header size: 1
		// Code size: 19 (0x13)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldftn instance void XuperTvBridge.BridgeForm::'<BeginSetup>b__11'(object)
		IL_0007: newobj instance void [mscorlib]System.Threading.WaitCallback::.ctor(object, native int)
		IL_000c: call bool [mscorlib]System.Threading.ThreadPool::QueueUserWorkItem(class [mscorlib]System.Threading.WaitCallback)
		IL_0011: pop
		IL_0012: ret
	} // end of method BridgeForm::BeginSetup

	.method private hidebysig 
		instance void StartServer () cil managed 
	{
		// Method begins at RVA 0x27c8
		// Header size: 12
		// Code size: 339 (0x153)
		.maxstack 5
		.locals init (
			[0] class [mscorlib]System.Threading.Thread,
			[1] class [mscorlib]System.Exception,
			[2] object[]
		)

		IL_0000: ldarg.0
		IL_0001: volatile.
		IL_0003: ldfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::running
		IL_0008: brfalse.s IL_000b

		IL_000a: ret
		.try
		{
			IL_000b: ldarg.0
			IL_000c: ldsfld class [System]System.Net.IPAddress [System]System.Net.IPAddress::Any
			IL_0011: ldc.i4 8787
			IL_0016: newobj instance void [System]System.Net.Sockets.TcpListener::.ctor(class [System]System.Net.IPAddress, int32)
			IL_001b: stfld class [System]System.Net.Sockets.TcpListener XuperTvBridge.BridgeForm::listener
			IL_0020: ldarg.0
			IL_0021: ldfld class [System]System.Net.Sockets.TcpListener XuperTvBridge.BridgeForm::listener
			IL_0026: ldc.i4.s 32
			IL_0028: callvirt instance void [System]System.Net.Sockets.TcpListener::Start(int32)
			IL_002d: ldarg.0
			IL_002e: ldc.i4.1
			IL_002f: volatile.
			IL_0031: stfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::running
			IL_0036: ldarg.0
			IL_0037: ldarg.0
			IL_0038: ldftn instance void XuperTvBridge.BridgeForm::AcceptLoop()
			IL_003e: newobj instance void [mscorlib]System.Threading.ThreadStart::.ctor(object, native int)
			IL_0043: newobj instance void [mscorlib]System.Threading.Thread::.ctor(class [mscorlib]System.Threading.ThreadStart)
			IL_0048: stloc.0
			IL_0049: ldloc.0
			IL_004a: ldc.i4.1
			IL_004b: callvirt instance void [mscorlib]System.Threading.Thread::set_IsBackground(bool)
			IL_0050: ldloc.0
			IL_0051: stfld class [mscorlib]System.Threading.Thread XuperTvBridge.BridgeForm::acceptThread
			IL_0056: ldarg.0
			IL_0057: ldfld class [mscorlib]System.Threading.Thread XuperTvBridge.BridgeForm::acceptThread
			IL_005c: callvirt instance void [mscorlib]System.Threading.Thread::Start()
			IL_0061: ldarg.0
			IL_0062: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
			IL_0067: ldstr "✓ Puente activo en {0}:{1} — Deja esta ventana abierta"
			IL_006c: ldarg.0
			IL_006d: ldfld string XuperTvBridge.BridgeForm::localIp
			IL_0072: ldc.i4 8787
			IL_0077: box [mscorlib]System.Int32
			IL_007c: call string [mscorlib]System.String::Format(string, object, object)
			IL_0081: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
			IL_0086: ldarg.0
			IL_0087: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
			IL_008c: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::SuccessGreen
			IL_0091: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
			IL_0096: ldarg.0
			IL_0097: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnToggle
			IL_009c: ldstr "Detener Puente"
			IL_00a1: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
			IL_00a6: ldarg.0
			IL_00a7: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnToggle
			IL_00ac: ldc.i4 185
			IL_00b1: ldc.i4.s 28
			IL_00b3: ldc.i4.s 48
			IL_00b5: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
			IL_00ba: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_BackColor(valuetype [System.Drawing]System.Drawing.Color)
			IL_00bf: ldarg.0
			IL_00c0: ldstr "Servidor listo en http://{0}:{1}/ping (codec: {2})"
			IL_00c5: ldarg.0
			IL_00c6: ldfld string XuperTvBridge.BridgeForm::localIp
			IL_00cb: ldc.i4 8787
			IL_00d0: box [mscorlib]System.Int32
			IL_00d5: ldarg.0
			IL_00d6: ldfld string XuperTvBridge.BridgeForm::encoderName
			IL_00db: call string [mscorlib]System.String::Format(string, object, object, object)
			IL_00e0: call instance void XuperTvBridge.BridgeForm::Log(string)
			IL_00e5: leave.s IL_0152
		} // end .try
		catch [mscorlib]System.Exception
		{
			IL_00e7: stloc.1
			IL_00e8: ldarg.0
			IL_00e9: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
			IL_00ee: ldstr "No se pudo abrir el puerto "
			IL_00f3: ldc.i4 8787
			IL_00f8: box [mscorlib]System.Int32
			IL_00fd: call string [mscorlib]System.String::Concat(object, object)
			IL_0102: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
			IL_0107: ldarg.0
			IL_0108: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
			IL_010d: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::ErrorRed
			IL_0112: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
			IL_0117: ldarg.0
			IL_0118: ldc.i4.4
			IL_0119: newarr [mscorlib]System.Object
			IL_011e: stloc.2
			IL_011f: ldloc.2
			IL_0120: ldc.i4.0
			IL_0121: ldstr "Error iniciando puerto "
			IL_0126: stelem.ref
			IL_0127: ldloc.2
			IL_0128: ldc.i4.1
			IL_0129: ldc.i4 8787
			IL_012e: box [mscorlib]System.Int32
			IL_0133: stelem.ref
			IL_0134: ldloc.2
			IL_0135: ldc.i4.2
			IL_0136: ldstr ": "
			IL_013b: stelem.ref
			IL_013c: ldloc.2
			IL_013d: ldc.i4.3
			IL_013e: ldloc.1
			IL_013f: callvirt instance string [mscorlib]System.Exception::get_Message()
			IL_0144: stelem.ref
			IL_0145: ldloc.2
			IL_0146: call string [mscorlib]System.String::Concat(object[])
			IL_014b: call instance void XuperTvBridge.BridgeForm::Log(string)
			IL_0150: leave.s IL_0152
		} // end handler

		IL_0152: ret
	} // end of method BridgeForm::StartServer

	.method private hidebysig 
		instance void StopServer () cil managed 
	{
		// Method begins at RVA 0x2938
		// Header size: 12
		// Code size: 126 (0x7e)
		.maxstack 2

		IL_0000: ldarg.0
		IL_0001: ldc.i4.0
		IL_0002: volatile.
		IL_0004: stfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::running
		.try
		{
			IL_0009: ldarg.0
			IL_000a: ldfld class [System]System.Net.Sockets.TcpListener XuperTvBridge.BridgeForm::listener
			IL_000f: brfalse.s IL_001c

			IL_0011: ldarg.0
			IL_0012: ldfld class [System]System.Net.Sockets.TcpListener XuperTvBridge.BridgeForm::listener
			IL_0017: callvirt instance void [System]System.Net.Sockets.TcpListener::Stop()

			IL_001c: leave.s IL_0021
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_001e: pop
			IL_001f: leave.s IL_0021
		} // end handler

		IL_0021: ldarg.0
		IL_0022: call instance void XuperTvBridge.BridgeForm::KillActiveStream()
		IL_0027: ldarg.0
		IL_0028: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
		IL_002d: ldstr "Puente detenido"
		IL_0032: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_0037: ldarg.0
		IL_0038: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
		IL_003d: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::WarnGold
		IL_0042: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0047: ldarg.0
		IL_0048: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnToggle
		IL_004d: ldstr "Iniciar Puente"
		IL_0052: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_0057: ldarg.0
		IL_0058: ldfld class [System.Windows.Forms]System.Windows.Forms.Button XuperTvBridge.BridgeForm::btnToggle
		IL_005d: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::AccentBlue
		IL_0062: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_BackColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0067: ldarg.0
		IL_0068: ldstr "Transmisión activa: detenida"
		IL_006d: call instance void XuperTvBridge.BridgeForm::SetStreamLabel(string)
		IL_0072: ldarg.0
		IL_0073: ldstr "Puente detenido."
		IL_0078: call instance void XuperTvBridge.BridgeForm::Log(string)
		IL_007d: ret
	} // end of method BridgeForm::StopServer

	.method private hidebysig 
		instance void ShutdownAll () cil managed 
	{
		// Method begins at RVA 0x29d4
		// Header size: 12
		// Code size: 40 (0x28)
		.maxstack 2

		IL_0000: ldarg.0
		IL_0001: ldc.i4.0
		IL_0002: volatile.
		IL_0004: stfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::running
		.try
		{
			IL_0009: ldarg.0
			IL_000a: ldfld class [System]System.Net.Sockets.TcpListener XuperTvBridge.BridgeForm::listener
			IL_000f: brfalse.s IL_001c

			IL_0011: ldarg.0
			IL_0012: ldfld class [System]System.Net.Sockets.TcpListener XuperTvBridge.BridgeForm::listener
			IL_0017: callvirt instance void [System]System.Net.Sockets.TcpListener::Stop()

			IL_001c: leave.s IL_0021
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_001e: pop
			IL_001f: leave.s IL_0021
		} // end handler

		IL_0021: ldarg.0
		IL_0022: call instance void XuperTvBridge.BridgeForm::KillActiveStream()
		IL_0027: ret
	} // end of method BridgeForm::ShutdownAll

	.method private hidebysig 
		instance void AcceptLoop () cil managed 
	{
		// Method begins at RVA 0x2a34
		// Header size: 12
		// Code size: 78 (0x4e)
		.maxstack 2
		.locals init (
			[0] class XuperTvBridge.BridgeForm/'<>c__DisplayClass15'
		)

		IL_0000: br.s IL_0043
		// loop start (head: IL_0043)
			.try
			{
				IL_0002: newobj instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass15'::.ctor()
				IL_0007: stloc.0
				IL_0008: ldloc.0
				IL_0009: ldarg.0
				IL_000a: stfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass15'::'<>4__this'
				IL_000f: ldloc.0
				IL_0010: ldarg.0
				IL_0011: ldfld class [System]System.Net.Sockets.TcpListener XuperTvBridge.BridgeForm::listener
				IL_0016: callvirt instance class [System]System.Net.Sockets.TcpClient [System]System.Net.Sockets.TcpListener::AcceptTcpClient()
				IL_001b: stfld class [System]System.Net.Sockets.TcpClient XuperTvBridge.BridgeForm/'<>c__DisplayClass15'::client
				IL_0020: ldloc.0
				IL_0021: ldftn instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass15'::'<AcceptLoop>b__14'(object)
				IL_0027: newobj instance void [mscorlib]System.Threading.WaitCallback::.ctor(object, native int)
				IL_002c: call bool [mscorlib]System.Threading.ThreadPool::QueueUserWorkItem(class [mscorlib]System.Threading.WaitCallback)
				IL_0031: pop
				IL_0032: leave.s IL_0043
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_0034: pop
				IL_0035: ldarg.0
				IL_0036: volatile.
				IL_0038: ldfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::running
				IL_003d: brtrue.s IL_0041

				IL_003f: leave.s IL_004d

				IL_0041: leave.s IL_0043
			} // end handler

			IL_0043: ldarg.0
			IL_0044: volatile.
			IL_0046: ldfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::running
			IL_004b: brtrue.s IL_0002
		// end loop

		IL_004d: ret
	} // end of method BridgeForm::AcceptLoop

	.method private hidebysig 
		instance void HandleClient (
			class [System]System.Net.Sockets.TcpClient client
		) cil managed 
	{
		// Method begins at RVA 0x2cd8
		// Header size: 12
		// Code size: 438 (0x1b6)
		.maxstack 6
		.locals init (
			[0] class [System]System.Net.Sockets.NetworkStream,
			[1] string,
			[2] string,
			[3] class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>,
			[4] uint8[],
			[5] int32,
			[6] string,
			[7] string,
			[8] string,
			[9] class [System]System.Net.Sockets.TcpClient
		)

		.try
		{
			IL_0000: ldarg.1
			IL_0001: ldc.i4 10000
			IL_0006: callvirt instance void [System]System.Net.Sockets.TcpClient::set_ReceiveTimeout(int32)
			IL_000b: ldarg.1
			IL_000c: ldc.i4 15000
			IL_0011: callvirt instance void [System]System.Net.Sockets.TcpClient::set_SendTimeout(int32)
			IL_0016: ldarg.1
			IL_0017: stloc.s 9
			.try
			{
				IL_0019: ldarg.1
				IL_001a: callvirt instance class [System]System.Net.Sockets.NetworkStream [System]System.Net.Sockets.TcpClient::GetStream()
				IL_001f: stloc.0
				.try
				{
					IL_0020: ldloc.0
					IL_0021: ldloca.s 1
					IL_0023: ldloca.s 2
					IL_0025: ldloca.s 3
					IL_0027: ldloca.s 4
					IL_0029: call bool XuperTvBridge.BridgeForm::ReadHttpRequest(class [System]System.Net.Sockets.NetworkStream, string&, string&, class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>&, uint8[]&)
					IL_002e: brtrue.s IL_0035

					IL_0030: leave IL_01b5

					IL_0035: ldloc.2
					IL_0036: ldc.i4.s 63
					IL_0038: callvirt instance int32 [mscorlib]System.String::IndexOf(char)
					IL_003d: stloc.s 5
					IL_003f: ldloc.s 5
					IL_0041: ldc.i4.0
					IL_0042: blt.s IL_004e

					IL_0044: ldloc.2
					IL_0045: ldc.i4.0
					IL_0046: ldloc.s 5
					IL_0048: callvirt instance string [mscorlib]System.String::Substring(int32, int32)
					IL_004d: stloc.2

					IL_004e: ldloc.1
					IL_004f: ldstr "GET"
					IL_0054: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_0059: brfalse.s IL_00a2

					IL_005b: ldloc.2
					IL_005c: ldstr "/ping"
					IL_0061: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_0066: brfalse.s IL_00a2

					IL_0068: newobj instance void [System.Web.Extensions]System.Web.Script.Serialization.JavaScriptSerializer::.ctor()
					IL_006d: ldc.i4.1
					IL_006e: ldstr "XuperTV-Puente-PC"
					IL_0073: ldarg.0
					IL_0074: ldfld string XuperTvBridge.BridgeForm::encoderName
					IL_0079: ldarg.0
					IL_007a: ldfld string XuperTvBridge.BridgeForm::localIp
					IL_007f: ldc.i4 8787
					IL_0084: newobj instance void class '<>f__AnonymousType0`5'<bool, string, string, string, int32>::.ctor(!0, !1, !2, !3, !4)
					IL_0089: call instance string [System.Web.Extensions]System.Web.Script.Serialization.JavaScriptSerializer::Serialize(object)
					IL_008e: stloc.s 6
					IL_0090: ldloc.0
					IL_0091: ldc.i4 200
					IL_0096: ldloc.s 6
					IL_0098: call void XuperTvBridge.BridgeForm::SendJson(class [System]System.Net.Sockets.NetworkStream, int32, string)
					IL_009d: leave IL_01b5

					IL_00a2: ldloc.1
					IL_00a3: ldstr "POST"
					IL_00a8: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_00ad: brfalse.s IL_00e2

					IL_00af: ldloc.2
					IL_00b0: ldstr "/stop"
					IL_00b5: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_00ba: brfalse.s IL_00e2

					IL_00bc: ldarg.0
					IL_00bd: call instance void XuperTvBridge.BridgeForm::KillActiveStream()
					IL_00c2: ldarg.0
					IL_00c3: ldstr "Transmisión activa: en espera de conexión desde el Roku"
					IL_00c8: call instance void XuperTvBridge.BridgeForm::SetStreamLabel(string)
					IL_00cd: ldloc.0
					IL_00ce: ldc.i4 200
					IL_00d3: ldstr "{\"ok\":true}"
					IL_00d8: call void XuperTvBridge.BridgeForm::SendJson(class [System]System.Net.Sockets.NetworkStream, int32, string)
					IL_00dd: leave IL_01b5

					IL_00e2: ldloc.1
					IL_00e3: ldstr "POST"
					IL_00e8: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_00ed: brfalse.s IL_0157

					IL_00ef: ldloc.2
					IL_00f0: ldstr "/session"
					IL_00f5: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_00fa: brfalse.s IL_0157

					IL_00fc: call class [mscorlib]System.Text.Encoding [mscorlib]System.Text.Encoding::get_UTF8()
					IL_0101: ldloc.s 4
					IL_0103: dup
					IL_0104: brtrue.s IL_010d

					IL_0106: pop
					IL_0107: ldc.i4.0
					IL_0108: newarr [mscorlib]System.Byte

					IL_010d: callvirt instance string [mscorlib]System.Text.Encoding::GetString(uint8[])
					IL_0112: stloc.s 7
					IL_0114: ldloc.3
					IL_0115: ldstr "Host"
					IL_011a: callvirt instance bool class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::ContainsKey(!0)
					IL_011f: brtrue.s IL_013d

					IL_0121: ldarg.0
					IL_0122: ldfld string XuperTvBridge.BridgeForm::localIp
					IL_0127: ldstr ":"
					IL_012c: ldc.i4 8787
					IL_0131: box [mscorlib]System.Int32
					IL_0136: call string [mscorlib]System.String::Concat(object, object, object)
					IL_013b: br.s IL_0148

					IL_013d: ldloc.3
					IL_013e: ldstr "Host"
					IL_0143: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::get_Item(!0)

					IL_0148: stloc.s 8
					IL_014a: ldarg.0
					IL_014b: ldloc.0
					IL_014c: ldloc.s 7
					IL_014e: ldloc.s 8
					IL_0150: call instance void XuperTvBridge.BridgeForm::HandleSession(class [System]System.Net.Sockets.NetworkStream, string, string)
					IL_0155: leave.s IL_01b5

					IL_0157: ldloc.1
					IL_0158: ldstr "GET"
					IL_015d: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_0162: brfalse.s IL_017c

					IL_0164: ldloc.2
					IL_0165: ldstr "/hls/"
					IL_016a: ldc.i4.5
					IL_016b: callvirt instance bool [mscorlib]System.String::StartsWith(string, valuetype [mscorlib]System.StringComparison)
					IL_0170: brfalse.s IL_017c

					IL_0172: ldarg.0
					IL_0173: ldloc.0
					IL_0174: ldloc.2
					IL_0175: call instance void XuperTvBridge.BridgeForm::HandleHlsFile(class [System]System.Net.Sockets.NetworkStream, string)
					IL_017a: leave.s IL_01b5

					IL_017c: ldloc.0
					IL_017d: ldc.i4 404
					IL_0182: ldstr "text/plain"
					IL_0187: ldstr "Not Found"
					IL_018c: ldstr ""
					IL_0191: call void XuperTvBridge.BridgeForm::SendText(class [System]System.Net.Sockets.NetworkStream, int32, string, string, string)
					IL_0196: leave.s IL_01a2
				} // end .try
				finally
				{
					IL_0198: ldloc.0
					IL_0199: brfalse.s IL_01a1

					IL_019b: ldloc.0
					IL_019c: callvirt instance void [mscorlib]System.IDisposable::Dispose()

					IL_01a1: endfinally
				} // end handler

				IL_01a2: leave.s IL_01b0
			} // end .try
			finally
			{
				IL_01a4: ldloc.s 9
				IL_01a6: brfalse.s IL_01af

				IL_01a8: ldloc.s 9
				IL_01aa: callvirt instance void [mscorlib]System.IDisposable::Dispose()

				IL_01af: endfinally
			} // end handler

			IL_01b0: leave.s IL_01b5
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_01b2: pop
			IL_01b3: leave.s IL_01b5
		} // end handler

		IL_01b5: ret
	} // end of method BridgeForm::HandleClient

	.method private hidebysig 
		instance void HandleSession (
			class [System]System.Net.Sockets.NetworkStream ns,
			string rawJson,
			string reqHost
		) cil managed 
	{
		// Method begins at RVA 0x3120
		// Header size: 12
		// Code size: 1355 (0x54b)
		.maxstack 10
		.locals init (
			[0] class [System.Web.Extensions]System.Web.Script.Serialization.JavaScriptSerializer,
			[1] class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>,
			[2] string,
			[3] int32,
			[4] class [mscorlib]System.Collections.Generic.List`1<string>,
			[5] object,
			[6] class [mscorlib]System.Collections.Generic.List`1<class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>>,
			[7] object,
			[8] class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>,
			[9] string,
			[10] string[],
			[11] int32,
			[12] int32,
			[13] string,
			[14] class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>,
			[15] class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>,
			[16] class [mscorlib]System.Text.StringBuilder,
			[17] int32,
			[18] bool[],
			[19] bool,
			[20] string,
			[21] string,
			[22] string,
			[23] string,
			[24] string,
			[25] string,
			[26] class [mscorlib]System.Collections.IEnumerator,
			[27] class [mscorlib]System.IDisposable,
			[28] class [mscorlib]System.Collections.IEnumerator,
			[29] class [mscorlib]System.IDisposable,
			[30] string[],
			[31] string[],
			[32] bool[],
			[33] bool[],
			[34] bool[],
			[35] int32,
			[36] string[],
			[37] int32,
			[38] valuetype [mscorlib]System.Guid,
			[39] string[]
		)

		IL_0000: ldarg.0
		IL_0001: ldfld string XuperTvBridge.BridgeForm::ffmpegPath
		IL_0006: call bool [mscorlib]System.String::IsNullOrEmpty(string)
		IL_000b: brfalse.s IL_001e

		IL_000d: ldarg.1
		IL_000e: ldc.i4 500
		IL_0013: ldstr "{\"ok\":false,\"error\":\"ffmpeg_no_encontrado\"}"
		IL_0018: call void XuperTvBridge.BridgeForm::SendJson(class [System]System.Net.Sockets.NetworkStream, int32, string)
		IL_001d: ret

		IL_001e: newobj instance void [System.Web.Extensions]System.Web.Script.Serialization.JavaScriptSerializer::.ctor()
		IL_0023: stloc.0
		IL_0024: ldloc.0
		IL_0025: ldarg.2
		IL_0026: callvirt instance !!0 [System.Web.Extensions]System.Web.Script.Serialization.JavaScriptSerializer::Deserialize<class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>>(string)
		IL_002b: stloc.1
		IL_002c: ldloc.1
		IL_002d: brtrue.s IL_0040

		IL_002f: ldarg.1
		IL_0030: ldc.i4 400
		IL_0035: ldstr "{\"ok\":false,\"error\":\"json_invalido\"}"
		IL_003a: call void XuperTvBridge.BridgeForm::SendJson(class [System]System.Net.Sockets.NetworkStream, int32, string)
		IL_003f: ret

		IL_0040: ldloc.1
		IL_0041: ldstr "title"
		IL_0046: callvirt instance bool class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::ContainsKey(!0)
		IL_004b: brfalse.s IL_005a

		IL_004d: ldloc.1
		IL_004e: ldstr "title"
		IL_0053: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_0058: brtrue.s IL_0061

		IL_005a: ldstr "Video HEVC"
		IL_005f: br.s IL_0071

		IL_0061: ldloc.1
		IL_0062: ldstr "title"
		IL_0067: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_006c: callvirt instance string [mscorlib]System.Object::ToString()

		IL_0071: stloc.2
		IL_0072: ldc.i4.0
		IL_0073: stloc.3
		IL_0074: ldloc.1
		IL_0075: ldstr "startSec"
		IL_007a: callvirt instance bool class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::ContainsKey(!0)
		IL_007f: brfalse.s IL_00a6

		IL_0081: ldloc.1
		IL_0082: ldstr "startSec"
		IL_0087: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_008c: brfalse.s IL_00a6

		IL_008e: ldloc.1
		IL_008f: ldstr "startSec"
		IL_0094: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_0099: callvirt instance string [mscorlib]System.Object::ToString()
		IL_009e: ldloca.s 3
		IL_00a0: call bool [mscorlib]System.Int32::TryParse(string, int32&)
		IL_00a5: pop

		IL_00a6: newobj instance void class [mscorlib]System.Collections.Generic.List`1<string>::.ctor()
		IL_00ab: stloc.s 4
		IL_00ad: ldloc.1
		IL_00ae: ldstr "urls"
		IL_00b3: callvirt instance bool class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::ContainsKey(!0)
		IL_00b8: brfalse.s IL_0133

		IL_00ba: ldloc.1
		IL_00bb: ldstr "urls"
		IL_00c0: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_00c5: isinst [mscorlib]System.Collections.ArrayList
		IL_00ca: brfalse.s IL_0133

		IL_00cc: ldloc.1
		IL_00cd: ldstr "urls"
		IL_00d2: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_00d7: castclass [mscorlib]System.Collections.ArrayList
		IL_00dc: callvirt instance class [mscorlib]System.Collections.IEnumerator [mscorlib]System.Collections.ArrayList::GetEnumerator()
		IL_00e1: stloc.s 26
		.try
		{
			IL_00e3: br.s IL_0113
			// loop start (head: IL_0113)
				IL_00e5: ldloc.s 26
				IL_00e7: callvirt instance object [mscorlib]System.Collections.IEnumerator::get_Current()
				IL_00ec: stloc.s 5
				IL_00ee: ldloc.s 5
				IL_00f0: brfalse.s IL_0113

				IL_00f2: ldloc.s 5
				IL_00f4: callvirt instance string [mscorlib]System.Object::ToString()
				IL_00f9: call bool [mscorlib]System.String::IsNullOrWhiteSpace(string)
				IL_00fe: brtrue.s IL_0113

				IL_0100: ldloc.s 4
				IL_0102: ldloc.s 5
				IL_0104: callvirt instance string [mscorlib]System.Object::ToString()
				IL_0109: callvirt instance string [mscorlib]System.String::Trim()
				IL_010e: callvirt instance void class [mscorlib]System.Collections.Generic.List`1<string>::Add(!0)

				IL_0113: ldloc.s 26
				IL_0115: callvirt instance bool [mscorlib]System.Collections.IEnumerator::MoveNext()
				IL_011a: brtrue.s IL_00e5
			// end loop

			IL_011c: leave.s IL_0133
		} // end .try
		finally
		{
			IL_011e: ldloc.s 26
			IL_0120: isinst [mscorlib]System.IDisposable
			IL_0125: stloc.s 27
			IL_0127: ldloc.s 27
			IL_0129: brfalse.s IL_0132

			IL_012b: ldloc.s 27
			IL_012d: callvirt instance void [mscorlib]System.IDisposable::Dispose()

			IL_0132: endfinally
		} // end handler

		IL_0133: ldloc.s 4
		IL_0135: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<string>::get_Count()
		IL_013a: brtrue.s IL_0172

		IL_013c: ldloc.1
		IL_013d: ldstr "url"
		IL_0142: callvirt instance bool class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::ContainsKey(!0)
		IL_0147: brfalse.s IL_0172

		IL_0149: ldloc.1
		IL_014a: ldstr "url"
		IL_014f: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_0154: brfalse.s IL_0172

		IL_0156: ldloc.s 4
		IL_0158: ldloc.1
		IL_0159: ldstr "url"
		IL_015e: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_0163: callvirt instance string [mscorlib]System.Object::ToString()
		IL_0168: callvirt instance string [mscorlib]System.String::Trim()
		IL_016d: callvirt instance void class [mscorlib]System.Collections.Generic.List`1<string>::Add(!0)

		IL_0172: ldloc.s 4
		IL_0174: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<string>::get_Count()
		IL_0179: brtrue.s IL_018c

		IL_017b: ldarg.1
		IL_017c: ldc.i4 400
		IL_0181: ldstr "{\"ok\":false,\"error\":\"sin_url\"}"
		IL_0186: call void XuperTvBridge.BridgeForm::SendJson(class [System]System.Net.Sockets.NetworkStream, int32, string)
		IL_018b: ret

		IL_018c: newobj instance void class [mscorlib]System.Collections.Generic.List`1<class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>>::.ctor()
		IL_0191: stloc.s 6
		IL_0193: ldloc.1
		IL_0194: ldstr "headerList"
		IL_0199: callvirt instance bool class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::ContainsKey(!0)
		IL_019e: brfalse.s IL_0202

		IL_01a0: ldloc.1
		IL_01a1: ldstr "headerList"
		IL_01a6: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_01ab: isinst [mscorlib]System.Collections.ArrayList
		IL_01b0: brfalse.s IL_0202

		IL_01b2: ldloc.1
		IL_01b3: ldstr "headerList"
		IL_01b8: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_01bd: castclass [mscorlib]System.Collections.ArrayList
		IL_01c2: callvirt instance class [mscorlib]System.Collections.IEnumerator [mscorlib]System.Collections.ArrayList::GetEnumerator()
		IL_01c7: stloc.s 28
		.try
		{
			IL_01c9: br.s IL_01e2
			// loop start (head: IL_01e2)
				IL_01cb: ldloc.s 28
				IL_01cd: callvirt instance object [mscorlib]System.Collections.IEnumerator::get_Current()
				IL_01d2: stloc.s 7
				IL_01d4: ldloc.s 6
				IL_01d6: ldloc.s 7
				IL_01d8: call class [mscorlib]System.Collections.Generic.Dictionary`2<string, string> XuperTvBridge.BridgeForm::ToStrDict(object)
				IL_01dd: callvirt instance void class [mscorlib]System.Collections.Generic.List`1<class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>>::Add(!0)

				IL_01e2: ldloc.s 28
				IL_01e4: callvirt instance bool [mscorlib]System.Collections.IEnumerator::MoveNext()
				IL_01e9: brtrue.s IL_01cb
			// end loop

			IL_01eb: leave.s IL_0202
		} // end .try
		finally
		{
			IL_01ed: ldloc.s 28
			IL_01ef: isinst [mscorlib]System.IDisposable
			IL_01f4: stloc.s 29
			IL_01f6: ldloc.s 29
			IL_01f8: brfalse.s IL_0201

			IL_01fa: ldloc.s 29
			IL_01fc: callvirt instance void [mscorlib]System.IDisposable::Dispose()

			IL_0201: endfinally
		} // end handler

		IL_0202: ldloc.1
		IL_0203: ldstr "headers"
		IL_0208: callvirt instance bool class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::ContainsKey(!0)
		IL_020d: brtrue.s IL_0216

		IL_020f: newobj instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::.ctor()
		IL_0214: br.s IL_0226

		IL_0216: ldloc.1
		IL_0217: ldstr "headers"
		IL_021c: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_0221: call class [mscorlib]System.Collections.Generic.Dictionary`2<string, string> XuperTvBridge.BridgeForm::ToStrDict(object)

		IL_0226: stloc.s 8
		IL_0228: ldloc.1
		IL_0229: ldstr "audioInfo"
		IL_022e: callvirt instance bool class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::ContainsKey(!0)
		IL_0233: brfalse.s IL_0242

		IL_0235: ldloc.1
		IL_0236: ldstr "audioInfo"
		IL_023b: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_0240: brtrue.s IL_0249

		IL_0242: ldstr ""
		IL_0247: br.s IL_0259

		IL_0249: ldloc.1
		IL_024a: ldstr "audioInfo"
		IL_024f: callvirt instance !1 class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::get_Item(!0)
		IL_0254: callvirt instance string [mscorlib]System.Object::ToString()

		IL_0259: stloc.s 9
		IL_025b: ldarg.0
		IL_025c: ldstr "Solicitud Roku: {0} ({1} fuentes)"
		IL_0261: ldloc.2
		IL_0262: ldloc.s 4
		IL_0264: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<string>::get_Count()
		IL_0269: box [mscorlib]System.Int32
		IL_026e: call string [mscorlib]System.String::Format(string, object, object)
		IL_0273: call instance void XuperTvBridge.BridgeForm::Log(string)
		IL_0278: ldarg.0
		IL_0279: ldstr "Transmisión activa: preparando {0}..."
		IL_027e: ldloc.2
		IL_027f: call string [mscorlib]System.String::Format(string, object)
		IL_0284: call instance void XuperTvBridge.BridgeForm::SetStreamLabel(string)
		IL_0289: ldarg.0
		IL_028a: ldfld string XuperTvBridge.BridgeForm::encoderName
		IL_028f: ldstr "libx264"
		IL_0294: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0299: brtrue.s IL_02ba

		IL_029b: ldc.i4.2
		IL_029c: newarr [mscorlib]System.String
		IL_02a1: stloc.s 30
		IL_02a3: ldloc.s 30
		IL_02a5: ldc.i4.0
		IL_02a6: ldarg.0
		IL_02a7: ldfld string XuperTvBridge.BridgeForm::encoderName
		IL_02ac: stelem.ref
		IL_02ad: ldloc.s 30
		IL_02af: ldc.i4.1
		IL_02b0: ldstr "libx264"
		IL_02b5: stelem.ref
		IL_02b6: ldloc.s 30
		IL_02b8: br.s IL_02cd

		IL_02ba: ldc.i4.1
		IL_02bb: newarr [mscorlib]System.String
		IL_02c0: stloc.s 31
		IL_02c2: ldloc.s 31
		IL_02c4: ldc.i4.0
		IL_02c5: ldstr "libx264"
		IL_02ca: stelem.ref
		IL_02cb: ldloc.s 31

		IL_02cd: stloc.s 10
		IL_02cf: ldloc.s 4
		IL_02d1: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<string>::get_Count()
		IL_02d6: ldc.i4.3
		IL_02d7: call int32 [mscorlib]System.Math::Min(int32, int32)
		IL_02dc: stloc.s 11
		IL_02de: ldc.i4.0
		IL_02df: stloc.s 12
		IL_02e1: br IL_0526
		// loop start (head: IL_0526)
			IL_02e6: ldloc.s 4
			IL_02e8: ldloc.s 12
			IL_02ea: callvirt instance !0 class [mscorlib]System.Collections.Generic.List`1<string>::get_Item(int32)
			IL_02ef: stloc.s 13
			IL_02f1: ldloc.s 12
			IL_02f3: ldloc.s 6
			IL_02f5: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>>::get_Count()
			IL_02fa: bge.s IL_030d

			IL_02fc: ldloc.s 6
			IL_02fe: ldloc.s 12
			IL_0300: callvirt instance !0 class [mscorlib]System.Collections.Generic.List`1<class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>>::get_Item(int32)
			IL_0305: callvirt instance int32 class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::get_Count()
			IL_030a: ldc.i4.0
			IL_030b: bgt.s IL_0311

			IL_030d: ldloc.s 8
			IL_030f: br.s IL_031a

			IL_0311: ldloc.s 6
			IL_0313: ldloc.s 12
			IL_0315: callvirt instance !0 class [mscorlib]System.Collections.Generic.List`1<class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>>::get_Item(int32)

			IL_031a: stloc.s 14
			IL_031c: ldarg.0
			IL_031d: ldloc.s 13
			IL_031f: ldloc.s 14
			IL_0321: ldloc.s 9
			IL_0323: call instance class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm::ProbeAudioTracks(string, class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>, string)
			IL_0328: stloc.s 15
			IL_032a: ldloc.s 15
			IL_032c: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Count()
			IL_0331: ldc.i4.0
			IL_0332: ble.s IL_03ad

			IL_0334: newobj instance void [mscorlib]System.Text.StringBuilder::.ctor()
			IL_0339: stloc.s 16
			IL_033b: ldc.i4.0
			IL_033c: stloc.s 17
			IL_033e: br.s IL_038b
			// loop start (head: IL_038b)
				IL_0340: ldloc.s 17
				IL_0342: ldc.i4.0
				IL_0343: ble.s IL_0352

				IL_0345: ldloc.s 16
				IL_0347: ldstr ", "
				IL_034c: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
				IL_0351: pop

				IL_0352: ldloc.s 16
				IL_0354: ldloc.s 15
				IL_0356: ldloc.s 17
				IL_0358: callvirt instance !0 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Item(int32)
				IL_035d: ldfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::SrcAudioIndex
				IL_0362: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(int32)
				IL_0367: ldstr ":"
				IL_036c: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
				IL_0371: ldloc.s 15
				IL_0373: ldloc.s 17
				IL_0375: callvirt instance !0 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Item(int32)
				IL_037a: ldfld string XuperTvBridge.BridgeForm/AudioTrackInfo::DisplayName
				IL_037f: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
				IL_0384: pop
				IL_0385: ldloc.s 17
				IL_0387: ldc.i4.1
				IL_0388: add
				IL_0389: stloc.s 17

				IL_038b: ldloc.s 17
				IL_038d: ldloc.s 15
				IL_038f: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Count()
				IL_0394: blt.s IL_0340
			// end loop

			IL_0396: ldarg.0
			IL_0397: ldstr "Pistas de audio detectadas (orden): "
			IL_039c: ldloc.s 16
			IL_039e: callvirt instance string [mscorlib]System.Object::ToString()
			IL_03a3: call string [mscorlib]System.String::Concat(string, string)
			IL_03a8: call instance void XuperTvBridge.BridgeForm::Log(string)

			IL_03ad: ldloc.s 15
			IL_03af: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Count()
			IL_03b4: ldc.i4.2
			IL_03b5: bge.s IL_03c3

			IL_03b7: ldc.i4.1
			IL_03b8: newarr [mscorlib]System.Boolean
			IL_03bd: stloc.s 32
			IL_03bf: ldloc.s 32
			IL_03c1: br.s IL_03d2

			IL_03c3: ldc.i4.2
			IL_03c4: newarr [mscorlib]System.Boolean
			IL_03c9: stloc.s 33
			IL_03cb: ldloc.s 33
			IL_03cd: ldc.i4.0
			IL_03ce: ldc.i4.1
			IL_03cf: stelem.i1
			IL_03d0: ldloc.s 33

			IL_03d2: stloc.s 18
			IL_03d4: ldloc.s 18
			IL_03d6: stloc.s 34
			IL_03d8: ldc.i4.0
			IL_03d9: stloc.s 35
			IL_03db: br IL_0515
			// loop start (head: IL_0515)
				IL_03e0: ldloc.s 34
				IL_03e2: ldloc.s 35
				IL_03e4: ldelem.i1
				IL_03e5: stloc.s 19
				IL_03e7: ldloc.s 10
				IL_03e9: stloc.s 36
				IL_03eb: ldc.i4.0
				IL_03ec: stloc.s 37
				IL_03ee: br IL_0504
				// loop start (head: IL_0504)
					IL_03f3: ldloc.s 36
					IL_03f5: ldloc.s 37
					IL_03f7: ldelem.ref
					IL_03f8: stloc.s 20
					IL_03fa: call valuetype [mscorlib]System.Guid [mscorlib]System.Guid::NewGuid()
					IL_03ff: stloc.s 38
					IL_0401: ldloca.s 38
					IL_0403: ldstr "N"
					IL_0408: call instance string [mscorlib]System.Guid::ToString(string)
					IL_040d: ldc.i4.0
					IL_040e: ldc.i4.s 12
					IL_0410: callvirt instance string [mscorlib]System.String::Substring(int32, int32)
					IL_0415: stloc.s 21
					IL_0417: call string XuperTvBridge.BridgeForm::GetBridgeTempRoot()
					IL_041c: ldloc.s 21
					IL_041e: call string [mscorlib]System.IO.Path::Combine(string, string)
					IL_0423: stloc.s 22
					IL_0425: ldloc.s 22
					IL_0427: call class [mscorlib]System.IO.DirectoryInfo [mscorlib]System.IO.Directory::CreateDirectory(string)
					IL_042c: pop
					IL_042d: ldarg.0
					IL_042e: ldloc.s 21
					IL_0430: ldloc.s 22
					IL_0432: ldloc.2
					IL_0433: ldloc.s 13
					IL_0435: ldloc.s 14
					IL_0437: ldloc.s 20
					IL_0439: ldloc.3
					IL_043a: ldloc.s 15
					IL_043c: ldloc.s 19
					IL_043e: call instance bool XuperTvBridge.BridgeForm::LaunchTranscode(string, string, string, string, class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>, string, int32, class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>, bool)
					IL_0443: brfalse IL_04f8

					IL_0448: ldarg.3
					IL_0449: call bool [mscorlib]System.String::IsNullOrWhiteSpace(string)
					IL_044e: brfalse.s IL_046c

					IL_0450: ldarg.0
					IL_0451: ldfld string XuperTvBridge.BridgeForm::localIp
					IL_0456: ldstr ":"
					IL_045b: ldc.i4 8787
					IL_0460: box [mscorlib]System.Int32
					IL_0465: call string [mscorlib]System.String::Concat(object, object, object)
					IL_046a: br.s IL_046d

					IL_046c: ldarg.3

					IL_046d: stloc.s 23
					IL_046f: ldc.i4.5
					IL_0470: newarr [mscorlib]System.String
					IL_0475: stloc.s 39
					IL_0477: ldloc.s 39
					IL_0479: ldc.i4.0
					IL_047a: ldstr "http://"
					IL_047f: stelem.ref
					IL_0480: ldloc.s 39
					IL_0482: ldc.i4.1
					IL_0483: ldloc.s 23
					IL_0485: stelem.ref
					IL_0486: ldloc.s 39
					IL_0488: ldc.i4.2
					IL_0489: ldstr "/hls/"
					IL_048e: stelem.ref
					IL_048f: ldloc.s 39
					IL_0491: ldc.i4.3
					IL_0492: ldloc.s 21
					IL_0494: stelem.ref
					IL_0495: ldloc.s 39
					IL_0497: ldc.i4.4
					IL_0498: ldstr "/index.m3u8"
					IL_049d: stelem.ref
					IL_049e: ldloc.s 39
					IL_04a0: call string [mscorlib]System.String::Concat(string[])
					IL_04a5: stloc.s 24
					IL_04a7: ldarg.0
					IL_04a8: ldstr "Listo [{0}] -> {1}"
					IL_04ad: ldloc.s 20
					IL_04af: ldloc.s 24
					IL_04b1: call string [mscorlib]System.String::Format(string, object, object)
					IL_04b6: call instance void XuperTvBridge.BridgeForm::Log(string)
					IL_04bb: ldarg.0
					IL_04bc: ldstr "Transmitiendo ({0}): {1}"
					IL_04c1: ldloc.s 20
					IL_04c3: ldloc.2
					IL_04c4: call string [mscorlib]System.String::Format(string, object, object)
					IL_04c9: call instance void XuperTvBridge.BridgeForm::SetStreamLabel(string)
					IL_04ce: ldloc.0
					IL_04cf: ldc.i4.1
					IL_04d0: ldloc.s 21
					IL_04d2: ldloc.s 24
					IL_04d4: ldloc.s 20
					IL_04d6: ldloc.s 15
					IL_04d8: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Count()
					IL_04dd: newobj instance void class '<>f__AnonymousType1`5'<bool, string, string, string, int32>::.ctor(!0, !1, !2, !3, !4)
					IL_04e2: callvirt instance string [System.Web.Extensions]System.Web.Script.Serialization.JavaScriptSerializer::Serialize(object)
					IL_04e7: stloc.s 25
					IL_04e9: ldarg.1
					IL_04ea: ldc.i4 200
					IL_04ef: ldloc.s 25
					IL_04f1: call void XuperTvBridge.BridgeForm::SendJson(class [System]System.Net.Sockets.NetworkStream, int32, string)
					IL_04f6: leave.s IL_054a

					IL_04f8: ldarg.0
					IL_04f9: call instance void XuperTvBridge.BridgeForm::KillActiveStream()
					IL_04fe: ldloc.s 37
					IL_0500: ldc.i4.1
					IL_0501: add
					IL_0502: stloc.s 37

					IL_0504: ldloc.s 37
					IL_0506: ldloc.s 36
					IL_0508: ldlen
					IL_0509: conv.i4
					IL_050a: blt IL_03f3
				// end loop

				IL_050f: ldloc.s 35
				IL_0511: ldc.i4.1
				IL_0512: add
				IL_0513: stloc.s 35

				IL_0515: ldloc.s 35
				IL_0517: ldloc.s 34
				IL_0519: ldlen
				IL_051a: conv.i4
				IL_051b: blt IL_03e0
			// end loop

			IL_0520: ldloc.s 12
			IL_0522: ldc.i4.1
			IL_0523: add
			IL_0524: stloc.s 12

			IL_0526: ldloc.s 12
			IL_0528: ldloc.s 11
			IL_052a: blt IL_02e6
		// end loop

		IL_052f: ldarg.0
		IL_0530: ldstr "Transmisión activa: error al iniciar fuente"
		IL_0535: call instance void XuperTvBridge.BridgeForm::SetStreamLabel(string)
		IL_053a: ldarg.1
		IL_053b: ldc.i4 502
		IL_0540: ldstr "{\"ok\":false,\"error\":\"transcode_fallo\"}"
		IL_0545: call void XuperTvBridge.BridgeForm::SendJson(class [System]System.Net.Sockets.NetworkStream, int32, string)

		IL_054a: ret
	} // end of method BridgeForm::HandleSession

	.method private hidebysig static 
		string SanitizeIsoLang (
			string raw
		) cil managed 
	{
		// Method begins at RVA 0x3694
		// Header size: 12
		// Code size: 258 (0x102)
		.maxstack 2
		.locals init (
			[0] class [mscorlib]System.Text.StringBuilder,
			[1] char,
			[2] string,
			[3] string,
			[4] int32
		)

		IL_0000: ldarg.0
		IL_0001: call bool [mscorlib]System.String::IsNullOrEmpty(string)
		IL_0006: brfalse.s IL_000e

		IL_0008: ldstr "und"
		IL_000d: ret

		IL_000e: newobj instance void [mscorlib]System.Text.StringBuilder::.ctor()
		IL_0013: stloc.0
		IL_0014: ldarg.0
		IL_0015: callvirt instance string [mscorlib]System.String::ToLowerInvariant()
		IL_001a: stloc.3
		IL_001b: ldc.i4.0
		IL_001c: stloc.s 4
		IL_001e: br.s IL_004a
		// loop start (head: IL_004a)
			IL_0020: ldloc.3
			IL_0021: ldloc.s 4
			IL_0023: callvirt instance char [mscorlib]System.String::get_Chars(int32)
			IL_0028: stloc.1
			IL_0029: ldloc.1
			IL_002a: ldc.i4.s 97
			IL_002c: blt.s IL_003b

			IL_002e: ldloc.1
			IL_002f: ldc.i4.s 122
			IL_0031: bgt.s IL_003b

			IL_0033: ldloc.0
			IL_0034: ldloc.1
			IL_0035: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(char)
			IL_003a: pop

			IL_003b: ldloc.0
			IL_003c: callvirt instance int32 [mscorlib]System.Text.StringBuilder::get_Length()
			IL_0041: ldc.i4.3
			IL_0042: bge.s IL_0054

			IL_0044: ldloc.s 4
			IL_0046: ldc.i4.1
			IL_0047: add
			IL_0048: stloc.s 4

			IL_004a: ldloc.s 4
			IL_004c: ldloc.3
			IL_004d: callvirt instance int32 [mscorlib]System.String::get_Length()
			IL_0052: blt.s IL_0020
		// end loop

		IL_0054: ldloc.0
		IL_0055: callvirt instance int32 [mscorlib]System.Text.StringBuilder::get_Length()
		IL_005a: ldc.i4.2
		IL_005b: bne.un IL_00ec

		IL_0060: ldloc.0
		IL_0061: callvirt instance string [mscorlib]System.Object::ToString()
		IL_0066: stloc.2
		IL_0067: ldloc.2
		IL_0068: ldstr "es"
		IL_006d: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0072: brfalse.s IL_007a

		IL_0074: ldstr "spa"
		IL_0079: ret

		IL_007a: ldloc.2
		IL_007b: ldstr "en"
		IL_0080: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0085: brfalse.s IL_008d

		IL_0087: ldstr "eng"
		IL_008c: ret

		IL_008d: ldloc.2
		IL_008e: ldstr "pt"
		IL_0093: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0098: brfalse.s IL_00a0

		IL_009a: ldstr "por"
		IL_009f: ret

		IL_00a0: ldloc.2
		IL_00a1: ldstr "fr"
		IL_00a6: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_00ab: brfalse.s IL_00b3

		IL_00ad: ldstr "fra"
		IL_00b2: ret

		IL_00b3: ldloc.2
		IL_00b4: ldstr "ja"
		IL_00b9: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_00be: brfalse.s IL_00c6

		IL_00c0: ldstr "jpn"
		IL_00c5: ret

		IL_00c6: ldloc.2
		IL_00c7: ldstr "it"
		IL_00cc: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_00d1: brfalse.s IL_00d9

		IL_00d3: ldstr "ita"
		IL_00d8: ret

		IL_00d9: ldloc.2
		IL_00da: ldstr "de"
		IL_00df: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_00e4: brfalse.s IL_00ec

		IL_00e6: ldstr "deu"
		IL_00eb: ret

		IL_00ec: ldloc.0
		IL_00ed: callvirt instance int32 [mscorlib]System.Text.StringBuilder::get_Length()
		IL_00f2: ldc.i4.2
		IL_00f3: bge.s IL_00fb

		IL_00f5: ldstr "und"
		IL_00fa: ret

		IL_00fb: ldloc.0
		IL_00fc: callvirt instance string [mscorlib]System.Object::ToString()
		IL_0101: ret
	} // end of method BridgeForm::SanitizeIsoLang

	.method private hidebysig static 
		void ClassifyAudioTrack (
			string rawTag,
			string titleTag,
			int32 fallbackNum,
			[out] string& isoLang,
			[out] string& displayName,
			[out] int32& priority
		) cil managed 
	{
		// Method begins at RVA 0x37a4
		// Header size: 12
		// Code size: 678 (0x2a6)
		.maxstack 4
		.locals init (
			[0] string
		)

		IL_0000: ldarg.0
		IL_0001: dup
		IL_0002: brtrue.s IL_000a

		IL_0004: pop
		IL_0005: ldstr ""

		IL_000a: ldstr " "
		IL_000f: ldarg.1
		IL_0010: dup
		IL_0011: brtrue.s IL_0019

		IL_0013: pop
		IL_0014: ldstr ""

		IL_0019: call string [mscorlib]System.String::Concat(string, string, string)
		IL_001e: callvirt instance string [mscorlib]System.String::Trim()
		IL_0023: callvirt instance string [mscorlib]System.String::ToLowerInvariant()
		IL_0028: stloc.0
		IL_0029: ldloc.0
		IL_002a: ldstr "latino"
		IL_002f: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_0034: brtrue.s IL_005d

		IL_0036: ldloc.0
		IL_0037: ldstr "latam"
		IL_003c: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_0041: brtrue.s IL_005d

		IL_0043: ldloc.0
		IL_0044: ldstr "419"
		IL_0049: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_004e: brtrue.s IL_005d

		IL_0050: ldloc.0
		IL_0051: ldstr "america"
		IL_0056: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_005b: brfalse.s IL_0071

		IL_005d: ldarg.3
		IL_005e: ldstr "spa"
		IL_0063: stind.ref
		IL_0064: ldarg.s displayName
		IL_0066: ldstr "Español Latino"
		IL_006b: stind.ref
		IL_006c: ldarg.s priority
		IL_006e: ldc.i4.0
		IL_006f: stind.i4
		IL_0070: ret

		IL_0071: ldloc.0
		IL_0072: ldstr "castellano"
		IL_0077: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_007c: brtrue.s IL_00a5

		IL_007e: ldloc.0
		IL_007f: ldstr "espana"
		IL_0084: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_0089: brtrue.s IL_00a5

		IL_008b: ldloc.0
		IL_008c: ldstr "españa"
		IL_0091: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_0096: brtrue.s IL_00a5

		IL_0098: ldloc.0
		IL_0099: ldstr "es-es"
		IL_009e: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_00a3: brfalse.s IL_00b9

		IL_00a5: ldarg.3
		IL_00a6: ldstr "spa"
		IL_00ab: stind.ref
		IL_00ac: ldarg.s displayName
		IL_00ae: ldstr "Español (Castellano)"
		IL_00b3: stind.ref
		IL_00b4: ldarg.s priority
		IL_00b6: ldc.i4.2
		IL_00b7: stind.i4
		IL_00b8: ret

		IL_00b9: ldloc.0
		IL_00ba: ldstr "es"
		IL_00bf: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_00c4: brtrue.s IL_0114

		IL_00c6: ldloc.0
		IL_00c7: ldstr "spa"
		IL_00cc: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_00d1: brtrue.s IL_0114

		IL_00d3: ldloc.0
		IL_00d4: ldstr "esp"
		IL_00d9: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_00de: brtrue.s IL_0114

		IL_00e0: ldloc.0
		IL_00e1: ldstr "español"
		IL_00e6: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_00eb: brtrue.s IL_0114

		IL_00ed: ldloc.0
		IL_00ee: ldstr "espanol"
		IL_00f3: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_00f8: brtrue.s IL_0114

		IL_00fa: ldloc.0
		IL_00fb: ldstr "spanish"
		IL_0100: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_0105: brtrue.s IL_0114

		IL_0107: ldloc.0
		IL_0108: ldstr "\\b(es|spa|esp)\\b"
		IL_010d: call bool [System]System.Text.RegularExpressions.Regex::IsMatch(string, string)
		IL_0112: brfalse.s IL_0128

		IL_0114: ldarg.3
		IL_0115: ldstr "spa"
		IL_011a: stind.ref
		IL_011b: ldarg.s displayName
		IL_011d: ldstr "Español"
		IL_0122: stind.ref
		IL_0123: ldarg.s priority
		IL_0125: ldc.i4.1
		IL_0126: stind.i4
		IL_0127: ret

		IL_0128: ldloc.0
		IL_0129: ldstr "en"
		IL_012e: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0133: brtrue.s IL_0176

		IL_0135: ldloc.0
		IL_0136: ldstr "eng"
		IL_013b: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0140: brtrue.s IL_0176

		IL_0142: ldloc.0
		IL_0143: ldstr "english"
		IL_0148: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_014d: brtrue.s IL_0176

		IL_014f: ldloc.0
		IL_0150: ldstr "ingles"
		IL_0155: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_015a: brtrue.s IL_0176

		IL_015c: ldloc.0
		IL_015d: ldstr "inglés"
		IL_0162: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_0167: brtrue.s IL_0176

		IL_0169: ldloc.0
		IL_016a: ldstr "\\b(en|eng)\\b"
		IL_016f: call bool [System]System.Text.RegularExpressions.Regex::IsMatch(string, string)
		IL_0174: brfalse.s IL_018a

		IL_0176: ldarg.3
		IL_0177: ldstr "eng"
		IL_017c: stind.ref
		IL_017d: ldarg.s displayName
		IL_017f: ldstr "English"
		IL_0184: stind.ref
		IL_0185: ldarg.s priority
		IL_0187: ldc.i4.3
		IL_0188: stind.i4
		IL_0189: ret

		IL_018a: ldloc.0
		IL_018b: ldstr "pt"
		IL_0190: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0195: brtrue.s IL_01d8

		IL_0197: ldloc.0
		IL_0198: ldstr "por"
		IL_019d: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_01a2: brtrue.s IL_01d8

		IL_01a4: ldloc.0
		IL_01a5: ldstr "portug"
		IL_01aa: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_01af: brtrue.s IL_01d8

		IL_01b1: ldloc.0
		IL_01b2: ldstr "brasil"
		IL_01b7: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_01bc: brtrue.s IL_01d8

		IL_01be: ldloc.0
		IL_01bf: ldstr "brazil"
		IL_01c4: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_01c9: brtrue.s IL_01d8

		IL_01cb: ldloc.0
		IL_01cc: ldstr "\\b(pt|por|pt-br)\\b"
		IL_01d1: call bool [System]System.Text.RegularExpressions.Regex::IsMatch(string, string)
		IL_01d6: brfalse.s IL_01ec

		IL_01d8: ldarg.3
		IL_01d9: ldstr "por"
		IL_01de: stind.ref
		IL_01df: ldarg.s displayName
		IL_01e1: ldstr "Português"
		IL_01e6: stind.ref
		IL_01e7: ldarg.s priority
		IL_01e9: ldc.i4.5
		IL_01ea: stind.i4
		IL_01eb: ret

		IL_01ec: ldloc.0
		IL_01ed: ldstr "fr"
		IL_01f2: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_01f7: brtrue.s IL_0220

		IL_01f9: ldloc.0
		IL_01fa: ldstr "fra"
		IL_01ff: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_0204: brtrue.s IL_0220

		IL_0206: ldloc.0
		IL_0207: ldstr "fre"
		IL_020c: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_0211: brtrue.s IL_0220

		IL_0213: ldloc.0
		IL_0214: ldstr "french"
		IL_0219: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_021e: brfalse.s IL_0234

		IL_0220: ldarg.3
		IL_0221: ldstr "fra"
		IL_0226: stind.ref
		IL_0227: ldarg.s displayName
		IL_0229: ldstr "Français"
		IL_022e: stind.ref
		IL_022f: ldarg.s priority
		IL_0231: ldc.i4.4
		IL_0232: stind.i4
		IL_0233: ret

		IL_0234: ldloc.0
		IL_0235: ldstr "jpn"
		IL_023a: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_023f: brtrue.s IL_025b

		IL_0241: ldloc.0
		IL_0242: ldstr "jap"
		IL_0247: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_024c: brtrue.s IL_025b

		IL_024e: ldloc.0
		IL_024f: ldstr "ja"
		IL_0254: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0259: brfalse.s IL_026f

		IL_025b: ldarg.3
		IL_025c: ldstr "jpn"
		IL_0261: stind.ref
		IL_0262: ldarg.s displayName
		IL_0264: ldstr "Japonés"
		IL_0269: stind.ref
		IL_026a: ldarg.s priority
		IL_026c: ldc.i4.4
		IL_026d: stind.i4
		IL_026e: ret

		IL_026f: ldarg.3
		IL_0270: ldarg.0
		IL_0271: call string XuperTvBridge.BridgeForm::SanitizeIsoLang(string)
		IL_0276: stind.ref
		IL_0277: ldarg.s displayName
		IL_0279: ldarg.3
		IL_027a: ldind.ref
		IL_027b: ldstr "und"
		IL_0280: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0285: brtrue.s IL_0290

		IL_0287: ldarg.3
		IL_0288: ldind.ref
		IL_0289: callvirt instance string [mscorlib]System.String::ToUpperInvariant()
		IL_028e: br.s IL_02a0

		IL_0290: ldstr "Audio "
		IL_0295: ldarg.2
		IL_0296: box [mscorlib]System.Int32
		IL_029b: call string [mscorlib]System.String::Concat(object, object)

		IL_02a0: stind.ref
		IL_02a1: ldarg.s priority
		IL_02a3: ldc.i4.4
		IL_02a4: stind.i4
		IL_02a5: ret
	} // end of method BridgeForm::ClassifyAudioTrack

	.method private hidebysig 
		instance class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> ProbeAudioTracks (
			string srcUrl,
			class [mscorlib]System.Collections.Generic.Dictionary`2<string, string> hdrs,
			string audioInfoCsv
		) cil managed 
	{
		// Method begins at RVA 0x3c0c
		// Header size: 12
		// Code size: 1178 (0x49a)
		.maxstack 5
		.locals init (
			[0] class [mscorlib]System.Text.StringBuilder,
			[1] valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, string>,
			[2] string,
			[3] string,
			[4] class [System]System.Diagnostics.ProcessStartInfo,
			[5] class [System]System.Diagnostics.Process,
			[6] class [System]System.Diagnostics.Process,
			[7] class [System]System.Diagnostics.DataReceivedEventHandler,
			[8] class XuperTvBridge.BridgeForm/'<>c__DisplayClass25',
			[9] int32,
			[10] class [mscorlib]System.Action,
			[11] class [System]System.Text.RegularExpressions.Regex,
			[12] class [System]System.Text.RegularExpressions.Regex,
			[13] class [System]System.Text.RegularExpressions.Regex,
			[14] class [mscorlib]System.Collections.Generic.List`1<string>,
			[15] string,
			[16] class [System]System.Text.RegularExpressions.Match,
			[17] class XuperTvBridge.BridgeForm/AudioTrackInfo,
			[18] class [System]System.Text.RegularExpressions.Match,
			[19] string,
			[20] string,
			[21] bool,
			[22] class [System]System.Diagnostics.ProcessStartInfo,
			[23] class XuperTvBridge.BridgeForm/'<>c__DisplayClass22',
			[24] class XuperTvBridge.BridgeForm/'<>c__DisplayClass20',
			[25] valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>,
			[26] char[],
			[27] class [mscorlib]System.Collections.Generic.List`1<string>,
			[28] valuetype [mscorlib]System.Collections.Generic.List`1/Enumerator<string>
		)

		IL_0000: newobj instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass20'::.ctor()
		IL_0005: stloc.s 24
		IL_0007: ldloc.s 24
		IL_0009: newobj instance void class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::.ctor()
		IL_000e: stfld class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm/'<>c__DisplayClass20'::list
		.try
		{
			IL_0013: newobj instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::.ctor()
			IL_0018: stloc.s 23
			IL_001a: ldloc.s 23
			IL_001c: ldloc.s 24
			IL_001e: stfld class XuperTvBridge.BridgeForm/'<>c__DisplayClass20' XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::'CS$<>8__locals21'
			IL_0023: newobj instance void [mscorlib]System.Text.StringBuilder::.ctor()
			IL_0028: stloc.0
			IL_0029: ldarg.2
			IL_002a: callvirt instance valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<!0, !1> class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::GetEnumerator()
			IL_002f: stloc.s 25
			.try
			{
				IL_0031: br.s IL_0069
				// loop start (head: IL_0069)
					IL_0033: ldloca.s 25
					IL_0035: call instance valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<!0, !1> valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>::get_Current()
					IL_003a: stloc.1
					IL_003b: ldloc.0
					IL_003c: ldloca.s 1
					IL_003e: call instance !0 valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, string>::get_Key()
					IL_0043: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
					IL_0048: ldstr ": "
					IL_004d: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
					IL_0052: ldloca.s 1
					IL_0054: call instance !1 valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, string>::get_Value()
					IL_0059: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
					IL_005e: ldstr "\r\n"
					IL_0063: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
					IL_0068: pop

					IL_0069: ldloca.s 25
					IL_006b: call instance bool valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>::MoveNext()
					IL_0070: brtrue.s IL_0033
				// end loop

				IL_0072: leave.s IL_0082
			} // end .try
			finally
			{
				IL_0074: ldloca.s 25
				IL_0076: constrained. valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>
				IL_007c: callvirt instance void [mscorlib]System.IDisposable::Dispose()
				IL_0081: endfinally
			} // end handler

			IL_0082: ldloc.0
			IL_0083: callvirt instance string [mscorlib]System.Object::ToString()
			IL_0088: ldstr "\""
			IL_008d: ldstr "\\\""
			IL_0092: callvirt instance string [mscorlib]System.String::Replace(string, string)
			IL_0097: stloc.2
			IL_0098: ldloc.2
			IL_0099: call bool [mscorlib]System.String::IsNullOrEmpty(string)
			IL_009e: brtrue.s IL_00ad

			IL_00a0: ldstr "-headers \"{0}\" "
			IL_00a5: ldloc.2
			IL_00a6: call string [mscorlib]System.String::Format(string, object)
			IL_00ab: br.s IL_00b2

			IL_00ad: ldstr ""

			IL_00b2: stloc.3
			IL_00b3: newobj instance void [System]System.Diagnostics.ProcessStartInfo::.ctor()
			IL_00b8: stloc.s 22
			IL_00ba: ldloc.s 22
			IL_00bc: ldarg.0
			IL_00bd: ldfld string XuperTvBridge.BridgeForm::ffmpegPath
			IL_00c2: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_FileName(string)
			IL_00c7: ldloc.s 22
			IL_00c9: ldstr "-hide_banner {0}-i \"{1}\""
			IL_00ce: ldloc.3
			IL_00cf: ldarg.1
			IL_00d0: call string [mscorlib]System.String::Format(string, object, object)
			IL_00d5: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_Arguments(string)
			IL_00da: ldloc.s 22
			IL_00dc: ldc.i4.0
			IL_00dd: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_UseShellExecute(bool)
			IL_00e2: ldloc.s 22
			IL_00e4: ldc.i4.1
			IL_00e5: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_RedirectStandardError(bool)
			IL_00ea: ldloc.s 22
			IL_00ec: ldc.i4.0
			IL_00ed: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_RedirectStandardOutput(bool)
			IL_00f2: ldloc.s 22
			IL_00f4: ldc.i4.1
			IL_00f5: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_CreateNoWindow(bool)
			IL_00fa: ldloc.s 22
			IL_00fc: stloc.s 4
			IL_00fe: ldloc.s 23
			IL_0100: newobj instance void class [mscorlib]System.Collections.Generic.List`1<string>::.ctor()
			IL_0105: stfld class [mscorlib]System.Collections.Generic.List`1<string> XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::lines
			IL_010a: ldnull
			IL_010b: stloc.s 7
			IL_010d: newobj instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::.ctor()
			IL_0112: stloc.s 8
			IL_0114: ldloc.s 8
			IL_0116: ldloc.s 23
			IL_0118: stfld class XuperTvBridge.BridgeForm/'<>c__DisplayClass22' XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::'CS$<>8__locals23'
			IL_011d: ldloc.s 8
			IL_011f: ldloc.s 24
			IL_0121: stfld class XuperTvBridge.BridgeForm/'<>c__DisplayClass20' XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::'CS$<>8__locals21'
			IL_0126: ldloc.s 8
			IL_0128: ldc.i4.0
			IL_0129: newobj instance void [mscorlib]System.Threading.ManualResetEvent::.ctor(bool)
			IL_012e: stfld class [mscorlib]System.Threading.ManualResetEvent XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::errDone
			.try
			{
				IL_0133: newobj instance void [System]System.Diagnostics.Process::.ctor()
				IL_0138: stloc.s 6
				IL_013a: ldloc.s 6
				IL_013c: ldloc.s 4
				IL_013e: callvirt instance void [System]System.Diagnostics.Process::set_StartInfo(class [System]System.Diagnostics.ProcessStartInfo)
				IL_0143: ldloc.s 6
				IL_0145: stloc.s 5
				.try
				{
					IL_0147: ldloc.s 5
					IL_0149: ldloc.s 7
					IL_014b: brtrue.s IL_015c

					IL_014d: ldloc.s 8
					IL_014f: ldftn instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::'<ProbeAudioTracks>b__1c'(object, class [System]System.Diagnostics.DataReceivedEventArgs)
					IL_0155: newobj instance void [System]System.Diagnostics.DataReceivedEventHandler::.ctor(object, native int)
					IL_015a: stloc.s 7

					IL_015c: ldloc.s 7
					IL_015e: callvirt instance void [System]System.Diagnostics.Process::add_ErrorDataReceived(class [System]System.Diagnostics.DataReceivedEventHandler)
					IL_0163: ldloc.s 5
					IL_0165: callvirt instance bool [System]System.Diagnostics.Process::Start()
					IL_016a: pop
					IL_016b: ldloc.s 5
					IL_016d: callvirt instance void [System]System.Diagnostics.Process::BeginErrorReadLine()
					IL_0172: ldloc.s 5
					IL_0174: ldc.i4 6000
					IL_0179: callvirt instance bool [System]System.Diagnostics.Process::WaitForExit(int32)
					IL_017e: brtrue.s IL_018c
					.try
					{
						IL_0180: ldloc.s 5
						IL_0182: callvirt instance void [System]System.Diagnostics.Process::Kill()
						IL_0187: leave.s IL_0193
					} // end .try
					catch [mscorlib]System.Object
					{
						IL_0189: pop
						IL_018a: leave.s IL_0193
					} // end handler

					IL_018c: ldloc.s 5
					IL_018e: callvirt instance void [System]System.Diagnostics.Process::WaitForExit()

					IL_0193: ldloc.s 8
					IL_0195: ldfld class [mscorlib]System.Threading.ManualResetEvent XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::errDone
					IL_019a: ldc.i4 1000
					IL_019f: callvirt instance bool [mscorlib]System.Threading.WaitHandle::WaitOne(int32)
					IL_01a4: pop
					IL_01a5: leave.s IL_01b3
				} // end .try
				finally
				{
					IL_01a7: ldloc.s 5
					IL_01a9: brfalse.s IL_01b2

					IL_01ab: ldloc.s 5
					IL_01ad: callvirt instance void [mscorlib]System.IDisposable::Dispose()

					IL_01b2: endfinally
				} // end handler

				IL_01b3: leave.s IL_01cb
			} // end .try
			finally
			{
				IL_01b5: ldloc.s 8
				IL_01b7: ldfld class [mscorlib]System.Threading.ManualResetEvent XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::errDone
				IL_01bc: brfalse.s IL_01ca

				IL_01be: ldloc.s 8
				IL_01c0: ldfld class [mscorlib]System.Threading.ManualResetEvent XuperTvBridge.BridgeForm/'<>c__DisplayClass25'::errDone
				IL_01c5: callvirt instance void [mscorlib]System.IDisposable::Dispose()

				IL_01ca: endfinally
			} // end handler

			IL_01cb: ldloc.s 23
			IL_01cd: ldarg.3
			IL_01ce: call bool [mscorlib]System.String::IsNullOrWhiteSpace(string)
			IL_01d3: brtrue.s IL_01ee

			IL_01d5: ldarg.3
			IL_01d6: ldc.i4.1
			IL_01d7: newarr [mscorlib]System.Char
			IL_01dc: stloc.s 26
			IL_01de: ldloc.s 26
			IL_01e0: ldc.i4.0
			IL_01e1: ldc.i4.s 44
			IL_01e3: stelem.i2
			IL_01e4: ldloc.s 26
			IL_01e6: ldc.i4.1
			IL_01e7: callvirt instance string[] [mscorlib]System.String::Split(char[], valuetype [mscorlib]System.StringSplitOptions)
			IL_01ec: br.s IL_01f4

			IL_01ee: ldc.i4.0
			IL_01ef: newarr [mscorlib]System.String

			IL_01f4: stfld string[] XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::hints
			IL_01f9: ldc.i4.0
			IL_01fa: stloc.s 9
			IL_01fc: ldloc.s 23
			IL_01fe: ldnull
			IL_01ff: stfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
			IL_0204: ldloc.s 23
			IL_0206: ldstr ""
			IL_020b: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw
			IL_0210: ldloc.s 23
			IL_0212: ldstr ""
			IL_0217: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curTitle
			IL_021c: ldloc.s 23
			IL_021e: ldftn instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::'<ProbeAudioTracks>b__1d'()
			IL_0224: newobj instance void [mscorlib]System.Action::.ctor(object, native int)
			IL_0229: stloc.s 10
			IL_022b: ldstr "^\\s*Stream\\s+#0:\\d+(?:\\[[^\\]]*\\])?(?:\\(([^)]*)\\))?:\\s*Audio:"
			IL_0230: ldc.i4.1
			IL_0231: newobj instance void [System]System.Text.RegularExpressions.Regex::.ctor(string, valuetype [System]System.Text.RegularExpressions.RegexOptions)
			IL_0236: stloc.s 11
			IL_0238: ldstr "^\\s*Stream\\s+#0:"
			IL_023d: ldc.i4.1
			IL_023e: newobj instance void [System]System.Text.RegularExpressions.Regex::.ctor(string, valuetype [System]System.Text.RegularExpressions.RegexOptions)
			IL_0243: stloc.s 12
			IL_0245: ldstr "^\\s*(language|title|handler_name)\\s*:\\s*(.+)$"
			IL_024a: ldc.i4.1
			IL_024b: newobj instance void [System]System.Text.RegularExpressions.Regex::.ctor(string, valuetype [System]System.Text.RegularExpressions.RegexOptions)
			IL_0250: stloc.s 13
			IL_0252: ldc.i4.0
			IL_0253: stloc.s 21
			.try
			{
				IL_0255: ldloc.s 23
				IL_0257: ldfld class [mscorlib]System.Collections.Generic.List`1<string> XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::lines
				IL_025c: dup
				IL_025d: stloc.s 27
				IL_025f: ldloca.s 21
				IL_0261: call void [mscorlib]System.Threading.Monitor::Enter(object, bool&)
				IL_0266: ldloc.s 23
				IL_0268: ldfld class [mscorlib]System.Collections.Generic.List`1<string> XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::lines
				IL_026d: newobj instance void class [mscorlib]System.Collections.Generic.List`1<string>::.ctor(class [mscorlib]System.Collections.Generic.IEnumerable`1<!0>)
				IL_0272: stloc.s 14
				IL_0274: leave.s IL_0282
			} // end .try
			finally
			{
				IL_0276: ldloc.s 21
				IL_0278: brfalse.s IL_0281

				IL_027a: ldloc.s 27
				IL_027c: call void [mscorlib]System.Threading.Monitor::Exit(object)

				IL_0281: endfinally
			} // end handler

			IL_0282: ldloc.s 14
			IL_0284: callvirt instance valuetype [mscorlib]System.Collections.Generic.List`1/Enumerator<!0> class [mscorlib]System.Collections.Generic.List`1<string>::GetEnumerator()
			IL_0289: stloc.s 28
			.try
			{
				IL_028b: br IL_0417
				// loop start (head: IL_0417)
					IL_0290: ldloca.s 28
					IL_0292: call instance !0 valuetype [mscorlib]System.Collections.Generic.List`1/Enumerator<string>::get_Current()
					IL_0297: stloc.s 15
					IL_0299: ldloc.s 11
					IL_029b: ldloc.s 15
					IL_029d: callvirt instance class [System]System.Text.RegularExpressions.Match [System]System.Text.RegularExpressions.Regex::Match(string)
					IL_02a2: stloc.s 16
					IL_02a4: ldloc.s 16
					IL_02a6: callvirt instance bool [System]System.Text.RegularExpressions.Group::get_Success()
					IL_02ab: brfalse.s IL_031d

					IL_02ad: ldloc.s 10
					IL_02af: callvirt instance void [mscorlib]System.Action::Invoke()
					IL_02b4: ldloc.s 23
					IL_02b6: newobj instance void XuperTvBridge.BridgeForm/AudioTrackInfo::.ctor()
					IL_02bb: stloc.s 17
					IL_02bd: ldloc.s 17
					IL_02bf: ldloc.s 9
					IL_02c1: stfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::SrcAudioIndex
					IL_02c6: ldloc.s 17
					IL_02c8: stfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
					IL_02cd: ldloc.s 23
					IL_02cf: ldloc.s 16
					IL_02d1: callvirt instance class [System]System.Text.RegularExpressions.GroupCollection [System]System.Text.RegularExpressions.Match::get_Groups()
					IL_02d6: ldc.i4.1
					IL_02d7: callvirt instance class [System]System.Text.RegularExpressions.Group [System]System.Text.RegularExpressions.GroupCollection::get_Item(int32)
					IL_02dc: callvirt instance bool [System]System.Text.RegularExpressions.Group::get_Success()
					IL_02e1: brtrue.s IL_02ea

					IL_02e3: ldstr ""
					IL_02e8: br.s IL_0301

					IL_02ea: ldloc.s 16
					IL_02ec: callvirt instance class [System]System.Text.RegularExpressions.GroupCollection [System]System.Text.RegularExpressions.Match::get_Groups()
					IL_02f1: ldc.i4.1
					IL_02f2: callvirt instance class [System]System.Text.RegularExpressions.Group [System]System.Text.RegularExpressions.GroupCollection::get_Item(int32)
					IL_02f7: callvirt instance string [System]System.Text.RegularExpressions.Capture::get_Value()
					IL_02fc: callvirt instance string [mscorlib]System.String::Trim()

					IL_0301: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw
					IL_0306: ldloc.s 23
					IL_0308: ldstr ""
					IL_030d: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curTitle
					IL_0312: ldloc.s 9
					IL_0314: ldc.i4.1
					IL_0315: add
					IL_0316: stloc.s 9
					IL_0318: br IL_0417

					IL_031d: ldloc.s 23
					IL_031f: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
					IL_0324: brfalse.s IL_033d

					IL_0326: ldloc.s 12
					IL_0328: ldloc.s 15
					IL_032a: callvirt instance bool [System]System.Text.RegularExpressions.Regex::IsMatch(string)
					IL_032f: brfalse.s IL_033d

					IL_0331: ldloc.s 10
					IL_0333: callvirt instance void [mscorlib]System.Action::Invoke()
					IL_0338: br IL_0417

					IL_033d: ldloc.s 23
					IL_033f: ldfld class XuperTvBridge.BridgeForm/AudioTrackInfo XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::current
					IL_0344: brfalse IL_0417

					IL_0349: ldloc.s 13
					IL_034b: ldloc.s 15
					IL_034d: callvirt instance class [System]System.Text.RegularExpressions.Match [System]System.Text.RegularExpressions.Regex::Match(string)
					IL_0352: stloc.s 18
					IL_0354: ldloc.s 18
					IL_0356: callvirt instance bool [System]System.Text.RegularExpressions.Group::get_Success()
					IL_035b: brfalse IL_0417

					IL_0360: ldloc.s 18
					IL_0362: callvirt instance class [System]System.Text.RegularExpressions.GroupCollection [System]System.Text.RegularExpressions.Match::get_Groups()
					IL_0367: ldc.i4.1
					IL_0368: callvirt instance class [System]System.Text.RegularExpressions.Group [System]System.Text.RegularExpressions.GroupCollection::get_Item(int32)
					IL_036d: callvirt instance string [System]System.Text.RegularExpressions.Capture::get_Value()
					IL_0372: callvirt instance string [mscorlib]System.String::Trim()
					IL_0377: callvirt instance string [mscorlib]System.String::ToLowerInvariant()
					IL_037c: stloc.s 19
					IL_037e: ldloc.s 18
					IL_0380: callvirt instance class [System]System.Text.RegularExpressions.GroupCollection [System]System.Text.RegularExpressions.Match::get_Groups()
					IL_0385: ldc.i4.2
					IL_0386: callvirt instance class [System]System.Text.RegularExpressions.Group [System]System.Text.RegularExpressions.GroupCollection::get_Item(int32)
					IL_038b: callvirt instance string [System]System.Text.RegularExpressions.Capture::get_Value()
					IL_0390: callvirt instance string [mscorlib]System.String::Trim()
					IL_0395: stloc.s 20
					IL_0397: ldloc.s 19
					IL_0399: ldstr "language"
					IL_039e: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_03a3: brfalse.s IL_03e4

					IL_03a5: ldloc.s 23
					IL_03a7: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw
					IL_03ac: call bool [mscorlib]System.String::IsNullOrEmpty(string)
					IL_03b1: brtrue.s IL_03d9

					IL_03b3: ldloc.s 23
					IL_03b5: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw
					IL_03ba: ldstr "und"
					IL_03bf: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_03c4: brtrue.s IL_03d9

					IL_03c6: ldloc.s 23
					IL_03c8: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw
					IL_03cd: ldstr "unk"
					IL_03d2: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_03d7: brfalse.s IL_03e4

					IL_03d9: ldloc.s 23
					IL_03db: ldloc.s 20
					IL_03dd: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curRaw
					IL_03e2: br.s IL_0417

					IL_03e4: ldloc.s 19
					IL_03e6: ldstr "title"
					IL_03eb: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_03f0: brtrue.s IL_0400

					IL_03f2: ldloc.s 19
					IL_03f4: ldstr "handler_name"
					IL_03f9: call bool [mscorlib]System.String::op_Equality(string, string)
					IL_03fe: brfalse.s IL_0417

					IL_0400: ldloc.s 23
					IL_0402: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curTitle
					IL_0407: call bool [mscorlib]System.String::IsNullOrEmpty(string)
					IL_040c: brfalse.s IL_0417

					IL_040e: ldloc.s 23
					IL_0410: ldloc.s 20
					IL_0412: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass22'::curTitle

					IL_0417: ldloca.s 28
					IL_0419: call instance bool valuetype [mscorlib]System.Collections.Generic.List`1/Enumerator<string>::MoveNext()
					IL_041e: brtrue IL_0290
				// end loop

				IL_0423: leave.s IL_0433
			} // end .try
			finally
			{
				IL_0425: ldloca.s 28
				IL_0427: constrained. valuetype [mscorlib]System.Collections.Generic.List`1/Enumerator<string>
				IL_042d: callvirt instance void [mscorlib]System.IDisposable::Dispose()
				IL_0432: endfinally
			} // end handler

			IL_0433: ldloc.s 10
			IL_0435: callvirt instance void [mscorlib]System.Action::Invoke()
			IL_043a: leave.s IL_043f
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_043c: pop
			IL_043d: leave.s IL_043f
		} // end handler

		IL_043f: ldloc.s 24
		IL_0441: ldfld class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm/'<>c__DisplayClass20'::list
		IL_0446: ldsfld class [mscorlib]System.Comparison`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm::'CS$<>9__CachedAnonymousMethodDelegate1f'
		IL_044b: brtrue.s IL_045e

		IL_044d: ldnull
		IL_044e: ldftn int32 XuperTvBridge.BridgeForm::'<ProbeAudioTracks>b__1e'(class XuperTvBridge.BridgeForm/AudioTrackInfo, class XuperTvBridge.BridgeForm/AudioTrackInfo)
		IL_0454: newobj instance void class [mscorlib]System.Comparison`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::.ctor(object, native int)
		IL_0459: stsfld class [mscorlib]System.Comparison`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm::'CS$<>9__CachedAnonymousMethodDelegate1f'

		IL_045e: ldsfld class [mscorlib]System.Comparison`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm::'CS$<>9__CachedAnonymousMethodDelegate1f'
		IL_0463: callvirt instance void class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::Sort(class [mscorlib]System.Comparison`1<!0>)
		IL_0468: ldloc.s 24
		IL_046a: ldfld class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm/'<>c__DisplayClass20'::list
		IL_046f: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Count()
		IL_0474: ldc.i4.4
		IL_0475: ble.s IL_0492

		IL_0477: ldloc.s 24
		IL_0479: ldfld class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm/'<>c__DisplayClass20'::list
		IL_047e: ldc.i4.4
		IL_047f: ldloc.s 24
		IL_0481: ldfld class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm/'<>c__DisplayClass20'::list
		IL_0486: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Count()
		IL_048b: ldc.i4.4
		IL_048c: sub
		IL_048d: callvirt instance void class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::RemoveRange(int32, int32)

		IL_0492: ldloc.s 24
		IL_0494: ldfld class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> XuperTvBridge.BridgeForm/'<>c__DisplayClass20'::list
		IL_0499: ret
	} // end of method BridgeForm::ProbeAudioTracks

	.method private hidebysig 
		instance bool LaunchTranscode (
			string sid,
			string dir,
			string title,
			string srcUrl,
			class [mscorlib]System.Collections.Generic.Dictionary`2<string, string> hdrs,
			string enc,
			int32 startSec,
			class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo> tracks,
			bool multiAudio
		) cil managed 
	{
		// Method begins at RVA 0x4278
		// Header size: 12
		// Code size: 1481 (0x5c9)
		.maxstack 5
		.locals init (
			[0] class [mscorlib]System.Text.StringBuilder,
			[1] valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, string>,
			[2] string,
			[3] string,
			[4] string,
			[5] string,
			[6] string,
			[7] class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>,
			[8] string,
			[9] class [mscorlib]System.Text.StringBuilder,
			[10] class [mscorlib]System.Text.StringBuilder,
			[11] class [mscorlib]System.Collections.Generic.Dictionary`2<string, int32>,
			[12] int32,
			[13] class XuperTvBridge.BridgeForm/AudioTrackInfo,
			[14] string,
			[15] int32,
			[16] string,
			[17] string,
			[18] int32,
			[19] string,
			[20] class [System]System.Diagnostics.ProcessStartInfo,
			[21] string,
			[22] class [mscorlib]System.IO.StreamWriter,
			[23] string,
			[24] string,
			[25] string,
			[26] valuetype [mscorlib]System.DateTime,
			[27] string,
			[28] int64,
			[29] bool,
			[30] class [System]System.Diagnostics.ProcessStartInfo,
			[31] class [System]System.Diagnostics.Process,
			[32] class XuperTvBridge.BridgeForm/'<>c__DisplayClass2d',
			[33] valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>,
			[34] object[],
			[35] object[],
			[36] object,
			[37] valuetype [mscorlib]System.DateTime
		)

		IL_0000: newobj instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::.ctor()
		IL_0005: stloc.s 32
		IL_0007: ldloc.s 32
		IL_0009: ldarg.0
		IL_000a: stfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::'<>4__this'
		IL_000f: ldarg.0
		IL_0010: call instance void XuperTvBridge.BridgeForm::KillActiveStream()
		IL_0015: newobj instance void [mscorlib]System.Text.StringBuilder::.ctor()
		IL_001a: stloc.0
		IL_001b: ldarg.s hdrs
		IL_001d: callvirt instance valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<!0, !1> class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::GetEnumerator()
		IL_0022: stloc.s 33
		.try
		{
			IL_0024: br.s IL_005c
			// loop start (head: IL_005c)
				IL_0026: ldloca.s 33
				IL_0028: call instance valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<!0, !1> valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>::get_Current()
				IL_002d: stloc.1
				IL_002e: ldloc.0
				IL_002f: ldloca.s 1
				IL_0031: call instance !0 valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, string>::get_Key()
				IL_0036: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
				IL_003b: ldstr ": "
				IL_0040: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
				IL_0045: ldloca.s 1
				IL_0047: call instance !1 valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, string>::get_Value()
				IL_004c: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
				IL_0051: ldstr "\r\n"
				IL_0056: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
				IL_005b: pop

				IL_005c: ldloca.s 33
				IL_005e: call instance bool valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>::MoveNext()
				IL_0063: brtrue.s IL_0026
			// end loop

			IL_0065: leave.s IL_0075
		} // end .try
		finally
		{
			IL_0067: ldloca.s 33
			IL_0069: constrained. valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>
			IL_006f: callvirt instance void [mscorlib]System.IDisposable::Dispose()
			IL_0074: endfinally
		} // end handler

		IL_0075: ldarg.s enc
		IL_0077: ldstr "h264_qsv"
		IL_007c: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0081: brfalse.s IL_008b

		IL_0083: ldstr "-vf \"scale=-2:min(1080\\,ih),format=nv12\" -c:v h264_qsv -profile:v high -level 4.1 -preset veryfast -b:v 4500k -maxrate 6000k -bufsize 9000k -g 48"
		IL_0088: stloc.2
		IL_0089: br.s IL_00a7

		IL_008b: ldarg.s enc
		IL_008d: ldstr "h264_nvenc"
		IL_0092: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_0097: brfalse.s IL_00a1

		IL_0099: ldstr "-vf \"scale=-2:min(1080\\,ih),format=yuv420p\" -c:v h264_nvenc -profile:v high -level 4.1 -preset p3 -b:v 4500k -maxrate 6000k -bufsize 9000k -g 48"
		IL_009e: stloc.2
		IL_009f: br.s IL_00a7

		IL_00a1: ldstr "-vf \"scale=-2:min(1080\\,ih),format=yuv420p\" -c:v libx264 -profile:v high -level 4.1 -preset veryfast -crf 22 -maxrate 5500k -bufsize 9000k -g 48"
		IL_00a6: stloc.2

		IL_00a7: ldarg.s startSec
		IL_00a9: ldc.i4.0
		IL_00aa: bgt.s IL_00b3

		IL_00ac: ldstr ""
		IL_00b1: br.s IL_00c4

		IL_00b3: ldstr "-ss {0} "
		IL_00b8: ldarg.s startSec
		IL_00ba: box [mscorlib]System.Int32
		IL_00bf: call string [mscorlib]System.String::Format(string, object)

		IL_00c4: stloc.3
		IL_00c5: ldarg.2
		IL_00c6: ldstr "index.m3u8"
		IL_00cb: call string [mscorlib]System.IO.Path::Combine(string, string)
		IL_00d0: stloc.s 4
		IL_00d2: ldloc.0
		IL_00d3: callvirt instance string [mscorlib]System.Object::ToString()
		IL_00d8: ldstr "\""
		IL_00dd: ldstr "\\\""
		IL_00e2: callvirt instance string [mscorlib]System.String::Replace(string, string)
		IL_00e7: stloc.s 5
		IL_00e9: ldloc.s 5
		IL_00eb: call bool [mscorlib]System.String::IsNullOrEmpty(string)
		IL_00f0: brtrue.s IL_0100

		IL_00f2: ldstr "-headers \"{0}\" "
		IL_00f7: ldloc.s 5
		IL_00f9: call string [mscorlib]System.String::Format(string, object)
		IL_00fe: br.s IL_0105

		IL_0100: ldstr ""

		IL_0105: stloc.s 6
		IL_0107: newobj instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::.ctor()
		IL_010c: stloc.s 7
		IL_010e: ldarg.s multiAudio
		IL_0110: brfalse IL_029e

		IL_0115: ldarg.s tracks
		IL_0117: brfalse IL_029e

		IL_011c: ldarg.s tracks
		IL_011e: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Count()
		IL_0123: ldc.i4.2
		IL_0124: blt IL_029e

		IL_0129: ldstr "-map 0:v:0 "
		IL_012e: newobj instance void [mscorlib]System.Text.StringBuilder::.ctor(string)
		IL_0133: stloc.s 9
		IL_0135: newobj instance void [mscorlib]System.Text.StringBuilder::.ctor()
		IL_013a: stloc.s 10
		IL_013c: newobj instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, int32>::.ctor()
		IL_0141: stloc.s 11
		IL_0143: ldc.i4.0
		IL_0144: stloc.s 12
		IL_0146: br IL_0219
		// loop start (head: IL_0219)
			IL_014b: ldarg.s tracks
			IL_014d: ldloc.s 12
			IL_014f: callvirt instance !0 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Item(int32)
			IL_0154: stloc.s 13
			IL_0156: ldloc.s 9
			IL_0158: ldstr "-map 0:a:{0} "
			IL_015d: ldloc.s 13
			IL_015f: ldfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::SrcAudioIndex
			IL_0164: box [mscorlib]System.Int32
			IL_0169: call string [mscorlib]System.String::Format(string, object)
			IL_016e: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
			IL_0173: pop
			IL_0174: ldloc.s 12
			IL_0176: ldc.i4.0
			IL_0177: ble.s IL_0186

			IL_0179: ldloc.s 10
			IL_017b: ldstr " "
			IL_0180: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
			IL_0185: pop

			IL_0186: ldloc.s 10
			IL_0188: ldstr "a:{0},agroup:aud,language:{1},default:{2}"
			IL_018d: ldloc.s 12
			IL_018f: box [mscorlib]System.Int32
			IL_0194: ldloc.s 13
			IL_0196: ldfld string XuperTvBridge.BridgeForm/AudioTrackInfo::IsoLang
			IL_019b: ldloc.s 12
			IL_019d: brfalse.s IL_01a6

			IL_019f: ldstr "no"
			IL_01a4: br.s IL_01ab

			IL_01a6: ldstr "yes"

			IL_01ab: call string [mscorlib]System.String::Format(string, object, object, object)
			IL_01b0: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
			IL_01b5: pop
			IL_01b6: ldloc.s 13
			IL_01b8: ldfld string XuperTvBridge.BridgeForm/AudioTrackInfo::DisplayName
			IL_01bd: stloc.s 14
			IL_01bf: ldc.i4.0
			IL_01c0: stloc.s 15
			IL_01c2: ldloc.s 11
			IL_01c4: ldloc.s 14
			IL_01c6: ldloca.s 15
			IL_01c8: callvirt instance bool class [mscorlib]System.Collections.Generic.Dictionary`2<string, int32>::TryGetValue(!0, !1&)
			IL_01cd: pop
			IL_01ce: ldloc.s 15
			IL_01d0: ldc.i4.1
			IL_01d1: add
			IL_01d2: stloc.s 15
			IL_01d4: ldloc.s 11
			IL_01d6: ldloc.s 14
			IL_01d8: ldloc.s 15
			IL_01da: callvirt instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, int32>::set_Item(!0, !1)
			IL_01df: ldloc.s 15
			IL_01e1: ldc.i4.1
			IL_01e2: ble.s IL_01f9

			IL_01e4: ldloc.s 14
			IL_01e6: ldstr " "
			IL_01eb: ldloc.s 15
			IL_01ed: box [mscorlib]System.Int32
			IL_01f2: call string [mscorlib]System.String::Concat(object, object, object)
			IL_01f7: stloc.s 14

			IL_01f9: ldloc.s 7
			IL_01fb: ldstr "audio_"
			IL_0200: ldloc.s 12
			IL_0202: box [mscorlib]System.Int32
			IL_0207: call string [mscorlib]System.String::Concat(object, object)
			IL_020c: ldloc.s 14
			IL_020e: callvirt instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::set_Item(!0, !1)
			IL_0213: ldloc.s 12
			IL_0215: ldc.i4.1
			IL_0216: add
			IL_0217: stloc.s 12

			IL_0219: ldloc.s 12
			IL_021b: ldarg.s tracks
			IL_021d: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Count()
			IL_0222: blt IL_014b
		// end loop

		IL_0227: ldloc.s 10
		IL_0229: ldstr " v:0,agroup:aud,name:video"
		IL_022e: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_0233: pop
		IL_0234: ldarg.2
		IL_0235: ldstr "seg_%v_%05d.ts"
		IL_023a: call string [mscorlib]System.IO.Path::Combine(string, string)
		IL_023f: stloc.s 16
		IL_0241: ldarg.2
		IL_0242: ldstr "stream_%v.m3u8"
		IL_0247: call string [mscorlib]System.IO.Path::Combine(string, string)
		IL_024c: stloc.s 17
		IL_024e: ldstr "-hide_banner -y -reconnect 1 -reconnect_streamed 1 -reconnect_delay_max 2 {0}{1}-i \"{2}\" {3}{4} -c:a aac -ac 2 -ar 48000 -b:a 192k -f hls -hls_time 2 -hls_list_size 0 -hls_playlist_type event -master_pl_name index.m3u8 -var_stream_map \"{5}\" -hls_segment_filename \"{6}\" \"{7}\""
		IL_0253: ldc.i4.8
		IL_0254: newarr [mscorlib]System.Object
		IL_0259: stloc.s 34
		IL_025b: ldloc.s 34
		IL_025d: ldc.i4.0
		IL_025e: ldloc.s 6
		IL_0260: stelem.ref
		IL_0261: ldloc.s 34
		IL_0263: ldc.i4.1
		IL_0264: ldloc.3
		IL_0265: stelem.ref
		IL_0266: ldloc.s 34
		IL_0268: ldc.i4.2
		IL_0269: ldarg.s srcUrl
		IL_026b: stelem.ref
		IL_026c: ldloc.s 34
		IL_026e: ldc.i4.3
		IL_026f: ldloc.s 9
		IL_0271: callvirt instance string [mscorlib]System.Object::ToString()
		IL_0276: stelem.ref
		IL_0277: ldloc.s 34
		IL_0279: ldc.i4.4
		IL_027a: ldloc.2
		IL_027b: stelem.ref
		IL_027c: ldloc.s 34
		IL_027e: ldc.i4.5
		IL_027f: ldloc.s 10
		IL_0281: callvirt instance string [mscorlib]System.Object::ToString()
		IL_0286: stelem.ref
		IL_0287: ldloc.s 34
		IL_0289: ldc.i4.6
		IL_028a: ldloc.s 16
		IL_028c: stelem.ref
		IL_028d: ldloc.s 34
		IL_028f: ldc.i4.7
		IL_0290: ldloc.s 17
		IL_0292: stelem.ref
		IL_0293: ldloc.s 34
		IL_0295: call string [mscorlib]System.String::Format(string, object[])
		IL_029a: stloc.s 8
		IL_029c: br.s IL_030e

		IL_029e: ldarg.s tracks
		IL_02a0: brfalse.s IL_02ac

		IL_02a2: ldarg.s tracks
		IL_02a4: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Count()
		IL_02a9: ldc.i4.0
		IL_02aa: bgt.s IL_02af

		IL_02ac: ldc.i4.0
		IL_02ad: br.s IL_02bc

		IL_02af: ldarg.s tracks
		IL_02b1: ldc.i4.0
		IL_02b2: callvirt instance !0 class [mscorlib]System.Collections.Generic.List`1<class XuperTvBridge.BridgeForm/AudioTrackInfo>::get_Item(int32)
		IL_02b7: ldfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::SrcAudioIndex

		IL_02bc: stloc.s 18
		IL_02be: ldarg.2
		IL_02bf: ldstr "seg_%05d.ts"
		IL_02c4: call string [mscorlib]System.IO.Path::Combine(string, string)
		IL_02c9: stloc.s 19
		IL_02cb: ldstr "-hide_banner -y -reconnect 1 -reconnect_streamed 1 -reconnect_delay_max 2 {0}{1}-i \"{2}\" -map 0:v:0 -map 0:a:{3}? {4} -c:a aac -ac 2 -ar 48000 -b:a 192k -f hls -hls_time 2 -hls_list_size 0 -hls_playlist_type event -hls_segment_filename \"{5}\" \"{6}\""
		IL_02d0: ldc.i4.7
		IL_02d1: newarr [mscorlib]System.Object
		IL_02d6: stloc.s 35
		IL_02d8: ldloc.s 35
		IL_02da: ldc.i4.0
		IL_02db: ldloc.s 6
		IL_02dd: stelem.ref
		IL_02de: ldloc.s 35
		IL_02e0: ldc.i4.1
		IL_02e1: ldloc.3
		IL_02e2: stelem.ref
		IL_02e3: ldloc.s 35
		IL_02e5: ldc.i4.2
		IL_02e6: ldarg.s srcUrl
		IL_02e8: stelem.ref
		IL_02e9: ldloc.s 35
		IL_02eb: ldc.i4.3
		IL_02ec: ldloc.s 18
		IL_02ee: box [mscorlib]System.Int32
		IL_02f3: stelem.ref
		IL_02f4: ldloc.s 35
		IL_02f6: ldc.i4.4
		IL_02f7: ldloc.2
		IL_02f8: stelem.ref
		IL_02f9: ldloc.s 35
		IL_02fb: ldc.i4.5
		IL_02fc: ldloc.s 19
		IL_02fe: stelem.ref
		IL_02ff: ldloc.s 35
		IL_0301: ldc.i4.6
		IL_0302: ldloc.s 4
		IL_0304: stelem.ref
		IL_0305: ldloc.s 35
		IL_0307: call string [mscorlib]System.String::Format(string, object[])
		IL_030c: stloc.s 8

		IL_030e: newobj instance void [System]System.Diagnostics.ProcessStartInfo::.ctor()
		IL_0313: stloc.s 30
		IL_0315: ldloc.s 30
		IL_0317: ldarg.0
		IL_0318: ldfld string XuperTvBridge.BridgeForm::ffmpegPath
		IL_031d: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_FileName(string)
		IL_0322: ldloc.s 30
		IL_0324: ldloc.s 8
		IL_0326: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_Arguments(string)
		IL_032b: ldloc.s 30
		IL_032d: ldc.i4.0
		IL_032e: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_UseShellExecute(bool)
		IL_0333: ldloc.s 30
		IL_0335: ldc.i4.1
		IL_0336: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_RedirectStandardError(bool)
		IL_033b: ldloc.s 30
		IL_033d: ldc.i4.0
		IL_033e: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_RedirectStandardOutput(bool)
		IL_0343: ldloc.s 30
		IL_0345: ldc.i4.1
		IL_0346: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_CreateNoWindow(bool)
		IL_034b: ldloc.s 30
		IL_034d: stloc.s 20
		IL_034f: ldloc.s 32
		IL_0351: newobj instance void [System]System.Diagnostics.Process::.ctor()
		IL_0356: stloc.s 31
		IL_0358: ldloc.s 31
		IL_035a: ldloc.s 20
		IL_035c: callvirt instance void [System]System.Diagnostics.Process::set_StartInfo(class [System]System.Diagnostics.ProcessStartInfo)
		IL_0361: ldloc.s 31
		IL_0363: ldc.i4.1
		IL_0364: callvirt instance void [System]System.Diagnostics.Process::set_EnableRaisingEvents(bool)
		IL_0369: ldloc.s 31
		IL_036b: stfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::proc
		IL_0370: ldc.i4.0
		IL_0371: stloc.s 29
		.try
		{
			IL_0373: ldarg.0
			IL_0374: ldfld object XuperTvBridge.BridgeForm::procLock
			IL_0379: dup
			IL_037a: stloc.s 36
			IL_037c: ldloca.s 29
			IL_037e: call void [mscorlib]System.Threading.Monitor::Enter(object, bool&)
			IL_0383: ldarg.0
			IL_0384: ldloc.s 32
			IL_0386: ldfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::proc
			IL_038b: stfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm::activeFfmpeg
			IL_0390: ldarg.0
			IL_0391: ldarg.1
			IL_0392: stfld string XuperTvBridge.BridgeForm::activeSid
			IL_0397: ldarg.0
			IL_0398: ldarg.2
			IL_0399: stfld string XuperTvBridge.BridgeForm::activeDir
			IL_039e: ldarg.0
			IL_039f: ldarg.3
			IL_03a0: stfld string XuperTvBridge.BridgeForm::activeTitle
			IL_03a5: ldarg.0
			IL_03a6: ldc.i4.0
			IL_03a7: volatile.
			IL_03a9: stfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::activeExited
			IL_03ae: ldarg.0
			IL_03af: ldc.i4.0
			IL_03b0: stfld int32 XuperTvBridge.BridgeForm::activeExitCode
			IL_03b5: ldarg.0
			IL_03b6: ldloc.s 7
			IL_03b8: stfld class [mscorlib]System.Collections.Generic.Dictionary`2<string, string> XuperTvBridge.BridgeForm::activeAudioNames
			IL_03bd: leave.s IL_03cb
		} // end .try
		finally
		{
			IL_03bf: ldloc.s 29
			IL_03c1: brfalse.s IL_03ca

			IL_03c3: ldloc.s 36
			IL_03c5: call void [mscorlib]System.Threading.Monitor::Exit(object)

			IL_03ca: endfinally
		} // end handler

		IL_03cb: call string XuperTvBridge.BridgeForm::GetBridgeTempRoot()
		IL_03d0: ldstr "last_ffmpeg.log"
		IL_03d5: call string [mscorlib]System.IO.Path::Combine(string, string)
		IL_03da: stloc.s 21
		IL_03dc: ldloc.s 32
		IL_03de: ldnull
		IL_03df: stfld class [mscorlib]System.IO.StreamWriter XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::ffLog
		.try
		{
			IL_03e4: ldloc.s 32
			IL_03e6: ldloc.s 21
			IL_03e8: ldc.i4.0
			IL_03e9: call class [mscorlib]System.Text.Encoding [mscorlib]System.Text.Encoding::get_UTF8()
			IL_03ee: newobj instance void [mscorlib]System.IO.StreamWriter::.ctor(string, bool, class [mscorlib]System.Text.Encoding)
			IL_03f3: stloc.s 22
			IL_03f5: ldloc.s 22
			IL_03f7: ldc.i4.1
			IL_03f8: callvirt instance void [mscorlib]System.IO.StreamWriter::set_AutoFlush(bool)
			IL_03fd: ldloc.s 22
			IL_03ff: stfld class [mscorlib]System.IO.StreamWriter XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::ffLog
			IL_0404: leave.s IL_0409
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_0406: pop
			IL_0407: leave.s IL_0409
		} // end handler

		IL_0409: ldloc.s 32
		IL_040b: ldfld class [mscorlib]System.IO.StreamWriter XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::ffLog
		IL_0410: brfalse.s IL_042f
		.try
		{
			IL_0412: ldloc.s 32
			IL_0414: ldfld class [mscorlib]System.IO.StreamWriter XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::ffLog
			IL_0419: ldstr "ARGS: "
			IL_041e: ldloc.s 8
			IL_0420: call string [mscorlib]System.String::Concat(string, string)
			IL_0425: callvirt instance void [mscorlib]System.IO.TextWriter::WriteLine(string)
			IL_042a: leave.s IL_042f
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_042c: pop
			IL_042d: leave.s IL_042f
		} // end handler

		IL_042f: ldloc.s 32
		IL_0431: ldfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::proc
		IL_0436: ldloc.s 32
		IL_0438: ldftn instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::'<LaunchTranscode>b__2b'(object, class [System]System.Diagnostics.DataReceivedEventArgs)
		IL_043e: newobj instance void [System]System.Diagnostics.DataReceivedEventHandler::.ctor(object, native int)
		IL_0443: callvirt instance void [System]System.Diagnostics.Process::add_ErrorDataReceived(class [System]System.Diagnostics.DataReceivedEventHandler)
		IL_0448: ldloc.s 32
		IL_044a: ldfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::proc
		IL_044f: ldloc.s 32
		IL_0451: ldftn instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::'<LaunchTranscode>b__2c'(object, class [mscorlib]System.EventArgs)
		IL_0457: newobj instance void [mscorlib]System.EventHandler::.ctor(object, native int)
		IL_045c: callvirt instance void [System]System.Diagnostics.Process::add_Exited(class [mscorlib]System.EventHandler)
		IL_0461: ldloc.s 32
		IL_0463: ldfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::proc
		IL_0468: callvirt instance bool [System]System.Diagnostics.Process::Start()
		IL_046d: pop
		IL_046e: ldloc.s 32
		IL_0470: ldfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm/'<>c__DisplayClass2d'::proc
		IL_0475: callvirt instance void [System]System.Diagnostics.Process::BeginErrorReadLine()
		IL_047a: ldarg.s multiAudio
		IL_047c: brtrue.s IL_0482

		IL_047e: ldloc.s 4
		IL_0480: br.s IL_048d

		IL_0482: ldarg.2
		IL_0483: ldstr "stream_video.m3u8"
		IL_0488: call string [mscorlib]System.IO.Path::Combine(string, string)

		IL_048d: stloc.s 23
		IL_048f: ldarg.s multiAudio
		IL_0491: brtrue.s IL_04a0

		IL_0493: ldarg.2
		IL_0494: ldstr "seg_00000.ts"
		IL_0499: call string [mscorlib]System.IO.Path::Combine(string, string)
		IL_049e: br.s IL_04ab

		IL_04a0: ldarg.2
		IL_04a1: ldstr "seg_video_00000.ts"
		IL_04a6: call string [mscorlib]System.IO.Path::Combine(string, string)

		IL_04ab: stloc.s 24
		IL_04ad: ldarg.s multiAudio
		IL_04af: brtrue.s IL_04b4

		IL_04b1: ldnull
		IL_04b2: br.s IL_04bf

		IL_04b4: ldarg.2
		IL_04b5: ldstr "seg_0_00000.ts"
		IL_04ba: call string [mscorlib]System.IO.Path::Combine(string, string)

		IL_04bf: stloc.s 25
		IL_04c1: call valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::get_UtcNow()
		IL_04c6: stloc.s 37
		IL_04c8: ldloca.s 37
		IL_04ca: ldc.r8 14
		IL_04d3: call instance valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::AddSeconds(float64)
		IL_04d8: stloc.s 26
		IL_04da: br IL_0593
		// loop start (head: IL_0593)
			IL_04df: ldloc.s 4
			IL_04e1: call bool [mscorlib]System.IO.File::Exists(string)
			IL_04e6: brfalse.s IL_055c

			IL_04e8: ldloc.s 23
			IL_04ea: call bool [mscorlib]System.IO.File::Exists(string)
			IL_04ef: brfalse.s IL_055c

			IL_04f1: ldloc.s 24
			IL_04f3: call bool [mscorlib]System.IO.File::Exists(string)
			IL_04f8: brfalse.s IL_055c

			IL_04fa: ldloc.s 25
			IL_04fc: brfalse.s IL_0507

			IL_04fe: ldloc.s 25
			IL_0500: call bool [mscorlib]System.IO.File::Exists(string)
			IL_0505: brfalse.s IL_055c

			IL_0507: ldloc.s 23
			IL_0509: call string XuperTvBridge.BridgeForm::ReadSharedText(string)
			IL_050e: stloc.s 27
			IL_0510: ldc.i4.0
			IL_0511: conv.i8
			IL_0512: stloc.s 28
			.try
			{
				IL_0514: ldloc.s 24
				IL_0516: newobj instance void [mscorlib]System.IO.FileInfo::.ctor(string)
				IL_051b: call instance int64 [mscorlib]System.IO.FileInfo::get_Length()
				IL_0520: stloc.s 28
				IL_0522: leave.s IL_0527
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_0524: pop
				IL_0525: leave.s IL_0527
			} // end handler

			IL_0527: ldloc.s 27
			IL_0529: call bool [mscorlib]System.String::IsNullOrEmpty(string)
			IL_052e: brtrue.s IL_055c

			IL_0530: ldloc.s 27
			IL_0532: ldstr ".ts"
			IL_0537: ldc.i4.5
			IL_0538: callvirt instance int32 [mscorlib]System.String::IndexOf(string, valuetype [mscorlib]System.StringComparison)
			IL_053d: ldc.i4.0
			IL_053e: blt.s IL_055c

			IL_0540: ldloc.s 28
			IL_0542: ldc.i4 2048
			IL_0547: conv.i8
			IL_0548: ble.s IL_055c

			IL_054a: ldloc.s 27
			IL_054c: ldstr "#EXTINF:0.000000"
			IL_0551: ldc.i4.5
			IL_0552: callvirt instance int32 [mscorlib]System.String::IndexOf(string, valuetype [mscorlib]System.StringComparison)
			IL_0557: ldc.i4.0
			IL_0558: bge.s IL_055c

			IL_055a: ldc.i4.1
			IL_055b: ret

			IL_055c: ldarg.0
			IL_055d: volatile.
			IL_055f: ldfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::activeExited
			IL_0564: brfalse.s IL_058c

			IL_0566: ldarg.0
			IL_0567: ldstr "ffmpeg salió prematuramente (code={0}, enc={1}, multi={2})"
			IL_056c: ldarg.0
			IL_056d: ldfld int32 XuperTvBridge.BridgeForm::activeExitCode
			IL_0572: box [mscorlib]System.Int32
			IL_0577: ldarg.s enc
			IL_0579: ldarg.s multiAudio
			IL_057b: box [mscorlib]System.Boolean
			IL_0580: call string [mscorlib]System.String::Format(string, object, object, object)
			IL_0585: call instance void XuperTvBridge.BridgeForm::Log(string)
			IL_058a: ldc.i4.0
			IL_058b: ret

			IL_058c: ldc.i4.s 120
			IL_058e: call void [mscorlib]System.Threading.Thread::Sleep(int32)

			IL_0593: call valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::get_UtcNow()
			IL_0598: ldloc.s 26
			IL_059a: call bool [mscorlib]System.DateTime::op_LessThan(valuetype [mscorlib]System.DateTime, valuetype [mscorlib]System.DateTime)
			IL_059f: brfalse.s IL_05ae

			IL_05a1: ldarg.0
			IL_05a2: volatile.
			IL_05a4: ldfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::running
			IL_05a9: brtrue IL_04df
		// end loop

		IL_05ae: ldarg.0
		IL_05af: ldstr "Timeout esperando primer segmento ({0}, multi={1})"
		IL_05b4: ldarg.s enc
		IL_05b6: ldarg.s multiAudio
		IL_05b8: box [mscorlib]System.Boolean
		IL_05bd: call string [mscorlib]System.String::Format(string, object, object)
		IL_05c2: call instance void XuperTvBridge.BridgeForm::Log(string)
		IL_05c7: ldc.i4.0
		IL_05c8: ret
	} // end of method BridgeForm::LaunchTranscode

	.method private hidebysig 
		instance void HandleHlsFile (
			class [System]System.Net.Sockets.NetworkStream ns,
			string path
		) cil managed 
	{
		// Method begins at RVA 0x4890
		// Header size: 12
		// Code size: 656 (0x290)
		.maxstack 5
		.locals init (
			[0] string[],
			[1] string,
			[2] string,
			[3] string,
			[4] class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>,
			[5] string,
			[6] valuetype [mscorlib]System.DateTime,
			[7] string,
			[8] int32,
			[9] valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, string>,
			[10] uint8[],
			[11] bool,
			[12] char[],
			[13] object,
			[14] valuetype [mscorlib]System.DateTime,
			[15] valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>
		)

		IL_0000: ldarg.2
		IL_0001: ldc.i4.1
		IL_0002: newarr [mscorlib]System.Char
		IL_0007: stloc.s 12
		IL_0009: ldloc.s 12
		IL_000b: ldc.i4.0
		IL_000c: ldc.i4.s 47
		IL_000e: stelem.i2
		IL_000f: ldloc.s 12
		IL_0011: ldc.i4.1
		IL_0012: callvirt instance string[] [mscorlib]System.String::Split(char[], valuetype [mscorlib]System.StringSplitOptions)
		IL_0017: stloc.0
		IL_0018: ldloc.0
		IL_0019: ldlen
		IL_001a: conv.i4
		IL_001b: ldc.i4.3
		IL_001c: beq.s IL_0039

		IL_001e: ldarg.1
		IL_001f: ldc.i4 404
		IL_0024: ldstr "text/plain"
		IL_0029: ldstr "Bad path"
		IL_002e: ldstr ""
		IL_0033: call void XuperTvBridge.BridgeForm::SendText(class [System]System.Net.Sockets.NetworkStream, int32, string, string, string)
		IL_0038: ret

		IL_0039: ldloc.0
		IL_003a: ldc.i4.1
		IL_003b: ldelem.ref
		IL_003c: stloc.1
		IL_003d: ldloc.0
		IL_003e: ldc.i4.2
		IL_003f: ldelem.ref
		IL_0040: call string [mscorlib]System.IO.Path::GetFileName(string)
		IL_0045: stloc.2
		IL_0046: ldc.i4.0
		IL_0047: stloc.s 11
		.try
		{
			IL_0049: ldarg.0
			IL_004a: ldfld object XuperTvBridge.BridgeForm::procLock
			IL_004f: dup
			IL_0050: stloc.s 13
			IL_0052: ldloca.s 11
			IL_0054: call void [mscorlib]System.Threading.Monitor::Enter(object, bool&)
			IL_0059: ldarg.0
			IL_005a: ldfld string XuperTvBridge.BridgeForm::activeSid
			IL_005f: ldloc.1
			IL_0060: call bool [mscorlib]System.String::op_Inequality(string, string)
			IL_0065: brtrue.s IL_0074

			IL_0067: ldarg.0
			IL_0068: ldfld string XuperTvBridge.BridgeForm::activeDir
			IL_006d: call bool [mscorlib]System.String::IsNullOrEmpty(string)
			IL_0072: brfalse.s IL_0093

			IL_0074: ldarg.1
			IL_0075: ldc.i4 404
			IL_007a: ldstr "text/plain"
			IL_007f: ldstr "Session expired"
			IL_0084: ldstr ""
			IL_0089: call void XuperTvBridge.BridgeForm::SendText(class [System]System.Net.Sockets.NetworkStream, int32, string, string, string)
			IL_008e: leave IL_0129

			IL_0093: ldarg.0
			IL_0094: ldfld string XuperTvBridge.BridgeForm::activeDir
			IL_0099: stloc.3
			IL_009a: ldarg.0
			IL_009b: ldfld class [mscorlib]System.Collections.Generic.Dictionary`2<string, string> XuperTvBridge.BridgeForm::activeAudioNames
			IL_00a0: stloc.s 4
			IL_00a2: leave.s IL_00b0
		} // end .try
		finally
		{
			IL_00a4: ldloc.s 11
			IL_00a6: brfalse.s IL_00af

			IL_00a8: ldloc.s 13
			IL_00aa: call void [mscorlib]System.Threading.Monitor::Exit(object)

			IL_00af: endfinally
		} // end handler

		IL_00b0: ldloc.3
		IL_00b1: ldloc.2
		IL_00b2: call string [mscorlib]System.IO.Path::Combine(string, string)
		IL_00b7: stloc.s 5
		IL_00b9: call valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::get_UtcNow()
		IL_00be: stloc.s 14
		IL_00c0: ldloca.s 14
		IL_00c2: ldc.r8 4
		IL_00cb: call instance valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::AddSeconds(float64)
		IL_00d0: stloc.s 6
		IL_00d2: br.s IL_00db
		// loop start (head: IL_00db)
			IL_00d4: ldc.i4.s 40
			IL_00d6: call void [mscorlib]System.Threading.Thread::Sleep(int32)

			IL_00db: ldloc.s 5
			IL_00dd: call bool [mscorlib]System.IO.File::Exists(string)
			IL_00e2: brtrue.s IL_0106

			IL_00e4: call valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::get_UtcNow()
			IL_00e9: ldloc.s 6
			IL_00eb: call bool [mscorlib]System.DateTime::op_LessThan(valuetype [mscorlib]System.DateTime, valuetype [mscorlib]System.DateTime)
			IL_00f0: brfalse.s IL_0106

			IL_00f2: ldarg.0
			IL_00f3: volatile.
			IL_00f5: ldfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::running
			IL_00fa: brfalse.s IL_0106

			IL_00fc: ldarg.0
			IL_00fd: volatile.
			IL_00ff: ldfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::activeExited
			IL_0104: brfalse.s IL_00d4
		// end loop

		IL_0106: ldloc.s 5
		IL_0108: call bool [mscorlib]System.IO.File::Exists(string)
		IL_010d: brtrue.s IL_012a

		IL_010f: ldarg.1
		IL_0110: ldc.i4 404
		IL_0115: ldstr "text/plain"
		IL_011a: ldstr "File not found"
		IL_011f: ldstr ""
		IL_0124: call void XuperTvBridge.BridgeForm::SendText(class [System]System.Net.Sockets.NetworkStream, int32, string, string, string)

		IL_0129: ret

		IL_012a: ldloc.2
		IL_012b: ldstr ".m3u8"
		IL_0130: ldc.i4.5
		IL_0131: callvirt instance bool [mscorlib]System.String::EndsWith(string, valuetype [mscorlib]System.StringComparison)
		IL_0136: brfalse IL_024a

		IL_013b: ldstr ""
		IL_0140: stloc.s 7
		IL_0142: ldc.i4.0
		IL_0143: stloc.s 8
		IL_0145: br.s IL_0166
		// loop start (head: IL_0166)
			IL_0147: ldloc.s 5
			IL_0149: call string XuperTvBridge.BridgeForm::ReadSharedText(string)
			IL_014e: stloc.s 7
			IL_0150: ldloc.s 7
			IL_0152: call bool [mscorlib]System.String::IsNullOrEmpty(string)
			IL_0157: brfalse.s IL_016b

			IL_0159: ldc.i4.s 30
			IL_015b: call void [mscorlib]System.Threading.Thread::Sleep(int32)
			IL_0160: ldloc.s 8
			IL_0162: ldc.i4.1
			IL_0163: add
			IL_0164: stloc.s 8

			IL_0166: ldloc.s 8
			IL_0168: ldc.i4.8
			IL_0169: blt.s IL_0147
		// end loop

		IL_016b: ldloc.2
		IL_016c: ldstr "index.m3u8"
		IL_0171: ldc.i4.5
		IL_0172: callvirt instance bool [mscorlib]System.String::Equals(string, valuetype [mscorlib]System.StringComparison)
		IL_0177: brfalse IL_0232

		IL_017c: ldloc.s 4
		IL_017e: brfalse IL_0232

		IL_0183: ldloc.s 4
		IL_0185: callvirt instance int32 class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::get_Count()
		IL_018a: ldc.i4.0
		IL_018b: ble IL_0232

		IL_0190: ldloc.s 7
		IL_0192: call bool [mscorlib]System.String::IsNullOrEmpty(string)
		IL_0197: brtrue IL_0232

		IL_019c: ldloc.s 4
		IL_019e: callvirt instance valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<!0, !1> class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::GetEnumerator()
		IL_01a3: stloc.s 15
		.try
		{
			IL_01a5: br.s IL_01e5
			// loop start (head: IL_01e5)
				IL_01a7: ldloca.s 15
				IL_01a9: call instance valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<!0, !1> valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>::get_Current()
				IL_01ae: stloc.s 9
				IL_01b0: ldloc.s 7
				IL_01b2: ldstr "NAME=\""
				IL_01b7: ldloca.s 9
				IL_01b9: call instance !0 valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, string>::get_Key()
				IL_01be: ldstr "\""
				IL_01c3: call string [mscorlib]System.String::Concat(string, string, string)
				IL_01c8: ldstr "NAME=\""
				IL_01cd: ldloca.s 9
				IL_01cf: call instance !1 valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, string>::get_Value()
				IL_01d4: ldstr "\""
				IL_01d9: call string [mscorlib]System.String::Concat(string, string, string)
				IL_01de: callvirt instance string [mscorlib]System.String::Replace(string, string)
				IL_01e3: stloc.s 7

				IL_01e5: ldloca.s 15
				IL_01e7: call instance bool valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>::MoveNext()
				IL_01ec: brtrue.s IL_01a7
			// end loop

			IL_01ee: leave.s IL_01fe
		} // end .try
		finally
		{
			IL_01f0: ldloca.s 15
			IL_01f2: constrained. valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, string>
			IL_01f8: callvirt instance void [mscorlib]System.IDisposable::Dispose()
			IL_01fd: endfinally
		} // end handler

		IL_01fe: ldloc.s 7
		IL_0200: ldstr "AUTOSELECT="
		IL_0205: callvirt instance bool [mscorlib]System.String::Contains(string)
		IL_020a: brtrue.s IL_0232

		IL_020c: ldloc.s 7
		IL_020e: ldstr "DEFAULT=YES,"
		IL_0213: ldstr "DEFAULT=YES,AUTOSELECT=YES,"
		IL_0218: callvirt instance string [mscorlib]System.String::Replace(string, string)
		IL_021d: stloc.s 7
		IL_021f: ldloc.s 7
		IL_0221: ldstr "DEFAULT=NO,"
		IL_0226: ldstr "DEFAULT=NO,AUTOSELECT=YES,"
		IL_022b: callvirt instance string [mscorlib]System.String::Replace(string, string)
		IL_0230: stloc.s 7

		IL_0232: ldarg.1
		IL_0233: ldc.i4 200
		IL_0238: ldstr "application/vnd.apple.mpegurl"
		IL_023d: ldloc.s 7
		IL_023f: ldstr "Cache-Control: no-cache\r\n"
		IL_0244: call void XuperTvBridge.BridgeForm::SendText(class [System]System.Net.Sockets.NetworkStream, int32, string, string, string)
		IL_0249: ret

		IL_024a: ldloc.s 5
		IL_024c: call uint8[] XuperTvBridge.BridgeForm::ReadSharedBytes(string)
		IL_0251: stloc.s 10
		IL_0253: ldloc.s 10
		IL_0255: brfalse.s IL_025d

		IL_0257: ldloc.s 10
		IL_0259: ldlen
		IL_025a: conv.i4
		IL_025b: brtrue.s IL_0278

		IL_025d: ldarg.1
		IL_025e: ldc.i4 503
		IL_0263: ldstr "text/plain"
		IL_0268: ldstr "Segment busy"
		IL_026d: ldstr ""
		IL_0272: call void XuperTvBridge.BridgeForm::SendText(class [System]System.Net.Sockets.NetworkStream, int32, string, string, string)
		IL_0277: ret

		IL_0278: ldarg.1
		IL_0279: ldc.i4 200
		IL_027e: ldstr "video/mp2t"
		IL_0283: ldloc.s 10
		IL_0285: ldstr "Cache-Control: public, max-age=3600\r\n"
		IL_028a: call void XuperTvBridge.BridgeForm::SendBytes(class [System]System.Net.Sockets.NetworkStream, int32, string, uint8[], string)
		IL_028f: ret
	} // end of method BridgeForm::HandleHlsFile

	.method private hidebysig 
		instance void KillActiveStream () cil managed 
	{
		// Method begins at RVA 0x4b98
		// Header size: 12
		// Code size: 175 (0xaf)
		.maxstack 2
		.locals init (
			[0] class [System]System.Diagnostics.Process,
			[1] bool,
			[2] class [mscorlib]System.Threading.WaitCallback,
			[3] class XuperTvBridge.BridgeForm/'<>c__DisplayClass33',
			[4] object
		)

		IL_0000: ldnull
		IL_0001: stloc.2
		IL_0002: newobj instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass33'::.ctor()
		IL_0007: stloc.3
		IL_0008: ldnull
		IL_0009: stloc.0
		IL_000a: ldloc.3
		IL_000b: ldnull
		IL_000c: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass33'::dirToClean
		IL_0011: ldc.i4.0
		IL_0012: stloc.1
		.try
		{
			IL_0013: ldarg.0
			IL_0014: ldfld object XuperTvBridge.BridgeForm::procLock
			IL_0019: dup
			IL_001a: stloc.s 4
			IL_001c: ldloca.s 1
			IL_001e: call void [mscorlib]System.Threading.Monitor::Enter(object, bool&)
			IL_0023: ldarg.0
			IL_0024: ldfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm::activeFfmpeg
			IL_0029: stloc.0
			IL_002a: ldloc.3
			IL_002b: ldarg.0
			IL_002c: ldfld string XuperTvBridge.BridgeForm::activeDir
			IL_0031: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass33'::dirToClean
			IL_0036: ldarg.0
			IL_0037: ldnull
			IL_0038: stfld class [System]System.Diagnostics.Process XuperTvBridge.BridgeForm::activeFfmpeg
			IL_003d: ldarg.0
			IL_003e: ldnull
			IL_003f: stfld string XuperTvBridge.BridgeForm::activeSid
			IL_0044: ldarg.0
			IL_0045: ldnull
			IL_0046: stfld string XuperTvBridge.BridgeForm::activeDir
			IL_004b: leave.s IL_0058
		} // end .try
		finally
		{
			IL_004d: ldloc.1
			IL_004e: brfalse.s IL_0057

			IL_0050: ldloc.s 4
			IL_0052: call void [mscorlib]System.Threading.Monitor::Exit(object)

			IL_0057: endfinally
		} // end handler

		IL_0058: ldloc.0
		IL_0059: brfalse.s IL_008a
		.try
		{
			IL_005b: ldloc.0
			IL_005c: callvirt instance bool [System]System.Diagnostics.Process::get_HasExited()
			IL_0061: brtrue.s IL_0069

			IL_0063: ldloc.0
			IL_0064: callvirt instance void [System]System.Diagnostics.Process::Kill()

			IL_0069: leave.s IL_006e
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_006b: pop
			IL_006c: leave.s IL_006e
		} // end handler
		.try
		{
			IL_006e: ldloc.0
			IL_006f: ldc.i4 1000
			IL_0074: callvirt instance bool [System]System.Diagnostics.Process::WaitForExit(int32)
			IL_0079: pop
			IL_007a: leave.s IL_007f
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_007c: pop
			IL_007d: leave.s IL_007f
		} // end handler
		.try
		{
			IL_007f: ldloc.0
			IL_0080: callvirt instance void [System]System.ComponentModel.Component::Dispose()
			IL_0085: leave.s IL_008a
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_0087: pop
			IL_0088: leave.s IL_008a
		} // end handler

		IL_008a: ldloc.3
		IL_008b: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass33'::dirToClean
		IL_0090: call bool [mscorlib]System.String::IsNullOrEmpty(string)
		IL_0095: brtrue.s IL_00ae

		IL_0097: ldloc.2
		IL_0098: brtrue.s IL_00a7

		IL_009a: ldloc.3
		IL_009b: ldftn instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass33'::'<KillActiveStream>b__31'(object)
		IL_00a1: newobj instance void [mscorlib]System.Threading.WaitCallback::.ctor(object, native int)
		IL_00a6: stloc.2

		IL_00a7: ldloc.2
		IL_00a8: call bool [mscorlib]System.Threading.ThreadPool::QueueUserWorkItem(class [mscorlib]System.Threading.WaitCallback)
		IL_00ad: pop

		IL_00ae: ret
	} // end of method BridgeForm::KillActiveStream

	.method private hidebysig static 
		string GetBridgeTempRoot () cil managed 
	{
		// Method begins at RVA 0x4c88
		// Header size: 12
		// Code size: 25 (0x19)
		.maxstack 2
		.locals init (
			[0] string
		)

		IL_0000: call string [mscorlib]System.IO.Path::GetTempPath()
		IL_0005: ldstr "XuperTvBridge"
		IL_000a: call string [mscorlib]System.IO.Path::Combine(string, string)
		IL_000f: stloc.0
		IL_0010: ldloc.0
		IL_0011: call class [mscorlib]System.IO.DirectoryInfo [mscorlib]System.IO.Directory::CreateDirectory(string)
		IL_0016: pop
		IL_0017: ldloc.0
		IL_0018: ret
	} // end of method BridgeForm::GetBridgeTempRoot

	.method private hidebysig static 
		void CleanupOldTempDirs () cil managed 
	{
		// Method begins at RVA 0x4cb0
		// Header size: 12
		// Code size: 49 (0x31)
		.maxstack 2
		.locals init (
			[0] string,
			[1] string,
			[2] string[],
			[3] int32
		)

		.try
		{
			IL_0000: call string XuperTvBridge.BridgeForm::GetBridgeTempRoot()
			IL_0005: stloc.0
			IL_0006: ldloc.0
			IL_0007: call string[] [mscorlib]System.IO.Directory::GetDirectories(string)
			IL_000c: stloc.2
			IL_000d: ldc.i4.0
			IL_000e: stloc.3
			IL_000f: br.s IL_0025
			// loop start (head: IL_0025)
				IL_0011: ldloc.2
				IL_0012: ldloc.3
				IL_0013: ldelem.ref
				IL_0014: stloc.1
				.try
				{
					IL_0015: ldloc.1
					IL_0016: ldc.i4.1
					IL_0017: call void [mscorlib]System.IO.Directory::Delete(string, bool)
					IL_001c: leave.s IL_0021
				} // end .try
				catch [mscorlib]System.Object
				{
					IL_001e: pop
					IL_001f: leave.s IL_0021
				} // end handler

				IL_0021: ldloc.3
				IL_0022: ldc.i4.1
				IL_0023: add
				IL_0024: stloc.3

				IL_0025: ldloc.3
				IL_0026: ldloc.2
				IL_0027: ldlen
				IL_0028: conv.i4
				IL_0029: blt.s IL_0011
			// end loop

			IL_002b: leave.s IL_0030
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_002d: pop
			IL_002e: leave.s IL_0030
		} // end handler

		IL_0030: ret
	} // end of method BridgeForm::CleanupOldTempDirs

	.method private hidebysig static 
		string ReadSharedText (
			string path
		) cil managed 
	{
		// Method begins at RVA 0x4d0c
		// Header size: 12
		// Code size: 62 (0x3e)
		.maxstack 4
		.locals init (
			[0] class [mscorlib]System.IO.FileStream,
			[1] class [mscorlib]System.IO.StreamReader,
			[2] string
		)

		.try
		{
			IL_0000: ldarg.0
			IL_0001: ldc.i4.3
			IL_0002: ldc.i4.1
			IL_0003: ldc.i4.7
			IL_0004: newobj instance void [mscorlib]System.IO.FileStream::.ctor(string, valuetype [mscorlib]System.IO.FileMode, valuetype [mscorlib]System.IO.FileAccess, valuetype [mscorlib]System.IO.FileShare)
			IL_0009: stloc.0
			.try
			{
				IL_000a: ldloc.0
				IL_000b: call class [mscorlib]System.Text.Encoding [mscorlib]System.Text.Encoding::get_UTF8()
				IL_0010: newobj instance void [mscorlib]System.IO.StreamReader::.ctor(class [mscorlib]System.IO.Stream, class [mscorlib]System.Text.Encoding)
				IL_0015: stloc.1
				.try
				{
					IL_0016: ldloc.1
					IL_0017: callvirt instance string [mscorlib]System.IO.TextReader::ReadToEnd()
					IL_001c: stloc.2
					IL_001d: leave.s IL_003c
				} // end .try
				finally
				{
					IL_001f: ldloc.1
					IL_0020: brfalse.s IL_0028

					IL_0022: ldloc.1
					IL_0023: callvirt instance void [mscorlib]System.IDisposable::Dispose()

					IL_0028: endfinally
				} // end handler
			} // end .try
			finally
			{
				IL_0029: ldloc.0
				IL_002a: brfalse.s IL_0032

				IL_002c: ldloc.0
				IL_002d: callvirt instance void [mscorlib]System.IDisposable::Dispose()

				IL_0032: endfinally
			} // end handler
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_0033: pop
			IL_0034: ldstr ""
			IL_0039: stloc.2
			IL_003a: leave.s IL_003c
		} // end handler

		IL_003c: ldloc.2
		IL_003d: ret
	} // end of method BridgeForm::ReadSharedText

	.method private hidebysig static 
		uint8[] ReadSharedBytes (
			string path
		) cil managed 
	{
		// Method begins at RVA 0x4d80
		// Header size: 12
		// Code size: 78 (0x4e)
		.maxstack 4
		.locals init (
			[0] int32,
			[1] class [mscorlib]System.IO.FileStream,
			[2] class [mscorlib]System.IO.MemoryStream,
			[3] uint8[]
		)

		IL_0000: ldc.i4.0
		IL_0001: stloc.0
		IL_0002: br.s IL_0046
		// loop start (head: IL_0046)
			.try
			{
				IL_0004: ldarg.0
				IL_0005: ldc.i4.3
				IL_0006: ldc.i4.1
				IL_0007: ldc.i4.7
				IL_0008: newobj instance void [mscorlib]System.IO.FileStream::.ctor(string, valuetype [mscorlib]System.IO.FileMode, valuetype [mscorlib]System.IO.FileAccess, valuetype [mscorlib]System.IO.FileShare)
				IL_000d: stloc.1
				.try
				{
					IL_000e: newobj instance void [mscorlib]System.IO.MemoryStream::.ctor()
					IL_0013: stloc.2
					.try
					{
						IL_0014: ldloc.1
						IL_0015: ldloc.2
						IL_0016: callvirt instance void [mscorlib]System.IO.Stream::CopyTo(class [mscorlib]System.IO.Stream)
						IL_001b: ldloc.2
						IL_001c: callvirt instance uint8[] [mscorlib]System.IO.MemoryStream::ToArray()
						IL_0021: stloc.3
						IL_0022: leave.s IL_004c
					} // end .try
					finally
					{
						IL_0024: ldloc.2
						IL_0025: brfalse.s IL_002d

						IL_0027: ldloc.2
						IL_0028: callvirt instance void [mscorlib]System.IDisposable::Dispose()

						IL_002d: endfinally
					} // end handler
				} // end .try
				finally
				{
					IL_002e: ldloc.1
					IL_002f: brfalse.s IL_0037

					IL_0031: ldloc.1
					IL_0032: callvirt instance void [mscorlib]System.IDisposable::Dispose()

					IL_0037: endfinally
				} // end handler
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_0038: pop
				IL_0039: ldc.i4.s 35
				IL_003b: call void [mscorlib]System.Threading.Thread::Sleep(int32)
				IL_0040: leave.s IL_0042
			} // end handler

			IL_0042: ldloc.0
			IL_0043: ldc.i4.1
			IL_0044: add
			IL_0045: stloc.0

			IL_0046: ldloc.0
			IL_0047: ldc.i4.6
			IL_0048: blt.s IL_0004
		// end loop

		IL_004a: ldnull
		IL_004b: ret

		IL_004c: ldloc.3
		IL_004d: ret
	} // end of method BridgeForm::ReadSharedBytes

	.method private hidebysig static 
		bool ReadHttpRequest (
			class [System]System.Net.Sockets.NetworkStream ns,
			[out] string& 'method',
			[out] string& path,
			[out] class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>& headers,
			[out] uint8[]& body
		) cil managed 
	{
		// Method begins at RVA 0x4e04
		// Header size: 12
		// Code size: 442 (0x1ba)
		.maxstack 5
		.locals init (
			[0] class [mscorlib]System.Collections.Generic.List`1<uint8>,
			[1] uint8[],
			[2] int32,
			[3] int32,
			[4] uint8,
			[5] string,
			[6] string[],
			[7] string[],
			[8] int32,
			[9] int32,
			[10] int32,
			[11] string,
			[12] string,
			[13] int32,
			[14] int32,
			[15] string[],
			[16] char[]
		)

		IL_0000: ldarg.1
		IL_0001: ldstr ""
		IL_0006: stind.ref
		IL_0007: ldarg.2
		IL_0008: ldstr ""
		IL_000d: stind.ref
		IL_000e: ldarg.3
		IL_000f: call class [mscorlib]System.StringComparer [mscorlib]System.StringComparer::get_OrdinalIgnoreCase()
		IL_0014: newobj instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::.ctor(class [mscorlib]System.Collections.Generic.IEqualityComparer`1<!0>)
		IL_0019: stind.ref
		IL_001a: ldarg.s body
		IL_001c: ldnull
		IL_001d: stind.ref
		IL_001e: newobj instance void class [mscorlib]System.Collections.Generic.List`1<uint8>::.ctor()
		IL_0023: stloc.0
		IL_0024: ldc.i4.1
		IL_0025: newarr [mscorlib]System.Byte
		IL_002a: stloc.1
		IL_002b: ldc.i4.0
		IL_002c: stloc.2
		IL_002d: br.s IL_0088
		// loop start (head: IL_0088)
			IL_002f: ldarg.0
			IL_0030: ldloc.1
			IL_0031: ldc.i4.0
			IL_0032: ldc.i4.1
			IL_0033: callvirt instance int32 [mscorlib]System.IO.Stream::Read(uint8[], int32, int32)
			IL_0038: stloc.3
			IL_0039: ldloc.3
			IL_003a: ldc.i4.0
			IL_003b: bgt.s IL_003f

			IL_003d: ldc.i4.0
			IL_003e: ret

			IL_003f: ldloc.1
			IL_0040: ldc.i4.0
			IL_0041: ldelem.u1
			IL_0042: stloc.s 4
			IL_0044: ldloc.0
			IL_0045: ldloc.s 4
			IL_0047: callvirt instance void class [mscorlib]System.Collections.Generic.List`1<uint8>::Add(!0)
			IL_004c: ldloc.2
			IL_004d: brtrue.s IL_0055

			IL_004f: ldloc.s 4
			IL_0051: ldc.i4.s 13
			IL_0053: beq.s IL_0073

			IL_0055: ldloc.2
			IL_0056: ldc.i4.1
			IL_0057: bne.un.s IL_005f

			IL_0059: ldloc.s 4
			IL_005b: ldc.i4.s 10
			IL_005d: beq.s IL_0073

			IL_005f: ldloc.2
			IL_0060: ldc.i4.2
			IL_0061: bne.un.s IL_0069

			IL_0063: ldloc.s 4
			IL_0065: ldc.i4.s 13
			IL_0067: beq.s IL_0073

			IL_0069: ldloc.2
			IL_006a: ldc.i4.3
			IL_006b: bne.un.s IL_007d

			IL_006d: ldloc.s 4
			IL_006f: ldc.i4.s 10
			IL_0071: bne.un.s IL_007d

			IL_0073: ldloc.2
			IL_0074: ldc.i4.1
			IL_0075: add
			IL_0076: stloc.2
			IL_0077: ldloc.2
			IL_0078: ldc.i4.4
			IL_0079: bne.un.s IL_0088

			IL_007b: br.s IL_0095

			IL_007d: ldloc.s 4
			IL_007f: ldc.i4.s 13
			IL_0081: beq.s IL_0086

			IL_0083: ldc.i4.0
			IL_0084: br.s IL_0087

			IL_0086: ldc.i4.1

			IL_0087: stloc.2

			IL_0088: ldloc.0
			IL_0089: callvirt instance int32 class [mscorlib]System.Collections.Generic.List`1<uint8>::get_Count()
			IL_008e: ldc.i4 32768
			IL_0093: blt.s IL_002f
		// end loop

		IL_0095: call class [mscorlib]System.Text.Encoding [mscorlib]System.Text.Encoding::get_ASCII()
		IL_009a: ldloc.0
		IL_009b: callvirt instance !0[] class [mscorlib]System.Collections.Generic.List`1<uint8>::ToArray()
		IL_00a0: callvirt instance string [mscorlib]System.Text.Encoding::GetString(uint8[])
		IL_00a5: stloc.s 5
		IL_00a7: ldloc.s 5
		IL_00a9: ldc.i4.1
		IL_00aa: newarr [mscorlib]System.String
		IL_00af: stloc.s 15
		IL_00b1: ldloc.s 15
		IL_00b3: ldc.i4.0
		IL_00b4: ldstr "\r\n"
		IL_00b9: stelem.ref
		IL_00ba: ldloc.s 15
		IL_00bc: ldc.i4.1
		IL_00bd: callvirt instance string[] [mscorlib]System.String::Split(string[], valuetype [mscorlib]System.StringSplitOptions)
		IL_00c2: stloc.s 6
		IL_00c4: ldloc.s 6
		IL_00c6: ldlen
		IL_00c7: conv.i4
		IL_00c8: brtrue.s IL_00cc

		IL_00ca: ldc.i4.0
		IL_00cb: ret

		IL_00cc: ldloc.s 6
		IL_00ce: ldc.i4.0
		IL_00cf: ldelem.ref
		IL_00d0: ldc.i4.1
		IL_00d1: newarr [mscorlib]System.Char
		IL_00d6: stloc.s 16
		IL_00d8: ldloc.s 16
		IL_00da: ldc.i4.0
		IL_00db: ldc.i4.s 32
		IL_00dd: stelem.i2
		IL_00de: ldloc.s 16
		IL_00e0: callvirt instance string[] [mscorlib]System.String::Split(char[])
		IL_00e5: stloc.s 7
		IL_00e7: ldloc.s 7
		IL_00e9: ldlen
		IL_00ea: conv.i4
		IL_00eb: ldc.i4.2
		IL_00ec: bge.s IL_00f0

		IL_00ee: ldc.i4.0
		IL_00ef: ret

		IL_00f0: ldarg.1
		IL_00f1: ldloc.s 7
		IL_00f3: ldc.i4.0
		IL_00f4: ldelem.ref
		IL_00f5: callvirt instance string [mscorlib]System.String::ToUpperInvariant()
		IL_00fa: stind.ref
		IL_00fb: ldarg.2
		IL_00fc: ldloc.s 7
		IL_00fe: ldc.i4.1
		IL_00ff: ldelem.ref
		IL_0100: stind.ref
		IL_0101: ldc.i4.0
		IL_0102: stloc.s 8
		IL_0104: ldc.i4.1
		IL_0105: stloc.s 9
		IL_0107: br.s IL_016f
		// loop start (head: IL_016f)
			IL_0109: ldloc.s 6
			IL_010b: ldloc.s 9
			IL_010d: ldelem.ref
			IL_010e: ldc.i4.s 58
			IL_0110: callvirt instance int32 [mscorlib]System.String::IndexOf(char)
			IL_0115: stloc.s 10
			IL_0117: ldloc.s 10
			IL_0119: ldc.i4.0
			IL_011a: ble.s IL_0169

			IL_011c: ldloc.s 6
			IL_011e: ldloc.s 9
			IL_0120: ldelem.ref
			IL_0121: ldc.i4.0
			IL_0122: ldloc.s 10
			IL_0124: callvirt instance string [mscorlib]System.String::Substring(int32, int32)
			IL_0129: callvirt instance string [mscorlib]System.String::Trim()
			IL_012e: stloc.s 11
			IL_0130: ldloc.s 6
			IL_0132: ldloc.s 9
			IL_0134: ldelem.ref
			IL_0135: ldloc.s 10
			IL_0137: ldc.i4.1
			IL_0138: add
			IL_0139: callvirt instance string [mscorlib]System.String::Substring(int32)
			IL_013e: callvirt instance string [mscorlib]System.String::Trim()
			IL_0143: stloc.s 12
			IL_0145: ldarg.3
			IL_0146: ldind.ref
			IL_0147: ldloc.s 11
			IL_0149: ldloc.s 12
			IL_014b: callvirt instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::set_Item(!0, !1)
			IL_0150: ldloc.s 11
			IL_0152: ldstr "Content-Length"
			IL_0157: ldc.i4.5
			IL_0158: callvirt instance bool [mscorlib]System.String::Equals(string, valuetype [mscorlib]System.StringComparison)
			IL_015d: brfalse.s IL_0169

			IL_015f: ldloc.s 12
			IL_0161: ldloca.s 8
			IL_0163: call bool [mscorlib]System.Int32::TryParse(string, int32&)
			IL_0168: pop

			IL_0169: ldloc.s 9
			IL_016b: ldc.i4.1
			IL_016c: add
			IL_016d: stloc.s 9

			IL_016f: ldloc.s 9
			IL_0171: ldloc.s 6
			IL_0173: ldlen
			IL_0174: conv.i4
			IL_0175: blt.s IL_0109
		// end loop

		IL_0177: ldloc.s 8
		IL_0179: ldc.i4.0
		IL_017a: ble.s IL_01b8

		IL_017c: ldloc.s 8
		IL_017e: ldc.i4 2097152
		IL_0183: bge.s IL_01b8

		IL_0185: ldarg.s body
		IL_0187: ldloc.s 8
		IL_0189: newarr [mscorlib]System.Byte
		IL_018e: stind.ref
		IL_018f: ldc.i4.0
		IL_0190: stloc.s 13
		IL_0192: br.s IL_01b2
		// loop start (head: IL_01b2)
			IL_0194: ldarg.0
			IL_0195: ldarg.s body
			IL_0197: ldind.ref
			IL_0198: ldloc.s 13
			IL_019a: ldloc.s 8
			IL_019c: ldloc.s 13
			IL_019e: sub
			IL_019f: callvirt instance int32 [mscorlib]System.IO.Stream::Read(uint8[], int32, int32)
			IL_01a4: stloc.s 14
			IL_01a6: ldloc.s 14
			IL_01a8: ldc.i4.0
			IL_01a9: ble.s IL_01b8

			IL_01ab: ldloc.s 13
			IL_01ad: ldloc.s 14
			IL_01af: add
			IL_01b0: stloc.s 13

			IL_01b2: ldloc.s 13
			IL_01b4: ldloc.s 8
			IL_01b6: blt.s IL_0194
		// end loop

		IL_01b8: ldc.i4.1
		IL_01b9: ret
	} // end of method BridgeForm::ReadHttpRequest

	.method private hidebysig static 
		void SendJson (
			class [System]System.Net.Sockets.NetworkStream ns,
			int32 code,
			string json
		) cil managed 
	{
		// Method begins at RVA 0x4fca
		// Header size: 1
		// Code size: 19 (0x13)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldarg.1
		IL_0002: ldstr "application/json; charset=utf-8"
		IL_0007: ldarg.2
		IL_0008: ldstr ""
		IL_000d: call void XuperTvBridge.BridgeForm::SendText(class [System]System.Net.Sockets.NetworkStream, int32, string, string, string)
		IL_0012: ret
	} // end of method BridgeForm::SendJson

	.method private hidebysig static 
		void SendText (
			class [System]System.Net.Sockets.NetworkStream ns,
			int32 code,
			string contentType,
			string text,
			[opt] string extraHeaders
		) cil managed 
	{
		.param [5] = ""
		// Method begins at RVA 0x4fde
		// Header size: 1
		// Code size: 31 (0x1f)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldarg.1
		IL_0002: ldarg.2
		IL_0003: call class [mscorlib]System.Text.Encoding [mscorlib]System.Text.Encoding::get_UTF8()
		IL_0008: ldarg.3
		IL_0009: dup
		IL_000a: brtrue.s IL_0012

		IL_000c: pop
		IL_000d: ldstr ""

		IL_0012: callvirt instance uint8[] [mscorlib]System.Text.Encoding::GetBytes(string)
		IL_0017: ldarg.s extraHeaders
		IL_0019: call void XuperTvBridge.BridgeForm::SendBytes(class [System]System.Net.Sockets.NetworkStream, int32, string, uint8[], string)
		IL_001e: ret
	} // end of method BridgeForm::SendText

	.method private hidebysig static 
		void SendBytes (
			class [System]System.Net.Sockets.NetworkStream ns,
			int32 code,
			string contentType,
			uint8[] data,
			[opt] string extraHeaders
		) cil managed 
	{
		.param [5] = ""
		// Method begins at RVA 0x5000
		// Header size: 12
		// Code size: 144 (0x90)
		.maxstack 4
		.locals init (
			[0] string,
			[1] string,
			[2] uint8[],
			[3] object[]
		)

		IL_0000: ldarg.1
		IL_0001: ldc.i4 200
		IL_0006: beq.s IL_002d

		IL_0008: ldarg.1
		IL_0009: ldc.i4 404
		IL_000e: beq.s IL_0026

		IL_0010: ldarg.1
		IL_0011: ldc.i4 503
		IL_0016: beq.s IL_001f

		IL_0018: ldstr "Error"
		IL_001d: br.s IL_0032

		IL_001f: ldstr "Service Unavailable"
		IL_0024: br.s IL_0032

		IL_0026: ldstr "Not Found"
		IL_002b: br.s IL_0032

		IL_002d: ldstr "OK"

		IL_0032: stloc.0
		IL_0033: ldstr "HTTP/1.1 {0} {1}\r\nContent-Type: {2}\r\nContent-Length: {3}\r\n{4}Connection: close\r\n\r\n"
		IL_0038: ldc.i4.5
		IL_0039: newarr [mscorlib]System.Object
		IL_003e: stloc.3
		IL_003f: ldloc.3
		IL_0040: ldc.i4.0
		IL_0041: ldarg.1
		IL_0042: box [mscorlib]System.Int32
		IL_0047: stelem.ref
		IL_0048: ldloc.3
		IL_0049: ldc.i4.1
		IL_004a: ldloc.0
		IL_004b: stelem.ref
		IL_004c: ldloc.3
		IL_004d: ldc.i4.2
		IL_004e: ldarg.2
		IL_004f: stelem.ref
		IL_0050: ldloc.3
		IL_0051: ldc.i4.3
		IL_0052: ldarg.3
		IL_0053: ldlen
		IL_0054: conv.i4
		IL_0055: box [mscorlib]System.Int32
		IL_005a: stelem.ref
		IL_005b: ldloc.3
		IL_005c: ldc.i4.4
		IL_005d: ldarg.s extraHeaders
		IL_005f: stelem.ref
		IL_0060: ldloc.3
		IL_0061: call string [mscorlib]System.String::Format(string, object[])
		IL_0066: stloc.1
		IL_0067: call class [mscorlib]System.Text.Encoding [mscorlib]System.Text.Encoding::get_ASCII()
		IL_006c: ldloc.1
		IL_006d: callvirt instance uint8[] [mscorlib]System.Text.Encoding::GetBytes(string)
		IL_0072: stloc.2
		IL_0073: ldarg.0
		IL_0074: ldloc.2
		IL_0075: ldc.i4.0
		IL_0076: ldloc.2
		IL_0077: ldlen
		IL_0078: conv.i4
		IL_0079: callvirt instance void [mscorlib]System.IO.Stream::Write(uint8[], int32, int32)
		IL_007e: ldarg.3
		IL_007f: ldlen
		IL_0080: conv.i4
		IL_0081: ldc.i4.0
		IL_0082: ble.s IL_008f

		IL_0084: ldarg.0
		IL_0085: ldarg.3
		IL_0086: ldc.i4.0
		IL_0087: ldarg.3
		IL_0088: ldlen
		IL_0089: conv.i4
		IL_008a: callvirt instance void [mscorlib]System.IO.Stream::Write(uint8[], int32, int32)

		IL_008f: ret
	} // end of method BridgeForm::SendBytes

	.method private hidebysig static 
		class [mscorlib]System.Collections.Generic.Dictionary`2<string, string> ToStrDict (
			object obj
		) cil managed 
	{
		// Method begins at RVA 0x509c
		// Header size: 12
		// Code size: 96 (0x60)
		.maxstack 3
		.locals init (
			[0] class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>,
			[1] class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>,
			[2] valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, object>,
			[3] valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, object>
		)

		IL_0000: newobj instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::.ctor()
		IL_0005: stloc.0
		IL_0006: ldarg.0
		IL_0007: isinst class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>
		IL_000c: stloc.1
		IL_000d: ldloc.1
		IL_000e: brtrue.s IL_0012

		IL_0010: ldloc.0
		IL_0011: ret

		IL_0012: ldloc.1
		IL_0013: callvirt instance valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<!0, !1> class [mscorlib]System.Collections.Generic.Dictionary`2<string, object>::GetEnumerator()
		IL_0018: stloc.3
		.try
		{
			IL_0019: br.s IL_0045
			// loop start (head: IL_0045)
				IL_001b: ldloca.s 3
				IL_001d: call instance valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<!0, !1> valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, object>::get_Current()
				IL_0022: stloc.2
				IL_0023: ldloca.s 2
				IL_0025: call instance !1 valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, object>::get_Value()
				IL_002a: brfalse.s IL_0045

				IL_002c: ldloc.0
				IL_002d: ldloca.s 2
				IL_002f: call instance !0 valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, object>::get_Key()
				IL_0034: ldloca.s 2
				IL_0036: call instance !1 valuetype [mscorlib]System.Collections.Generic.KeyValuePair`2<string, object>::get_Value()
				IL_003b: callvirt instance string [mscorlib]System.Object::ToString()
				IL_0040: callvirt instance void class [mscorlib]System.Collections.Generic.Dictionary`2<string, string>::set_Item(!0, !1)

				IL_0045: ldloca.s 3
				IL_0047: call instance bool valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, object>::MoveNext()
				IL_004c: brtrue.s IL_001b
			// end loop

			IL_004e: leave.s IL_005e
		} // end .try
		finally
		{
			IL_0050: ldloca.s 3
			IL_0052: constrained. valuetype [mscorlib]System.Collections.Generic.Dictionary`2/Enumerator<string, object>
			IL_0058: callvirt instance void [mscorlib]System.IDisposable::Dispose()
			IL_005d: endfinally
		} // end handler

		IL_005e: ldloc.0
		IL_005f: ret
	} // end of method BridgeForm::ToStrDict

	.method private hidebysig 
		instance void BtnFirewall_Click (
			object sender,
			class [mscorlib]System.EventArgs e
		) cil managed 
	{
		// Method begins at RVA 0x5118
		// Header size: 12
		// Code size: 179 (0xb3)
		.maxstack 4
		.locals init (
			[0] class [System]System.Diagnostics.ProcessStartInfo,
			[1] class [System]System.Diagnostics.Process,
			[2] class [System]System.Diagnostics.ProcessStartInfo,
			[3] class [mscorlib]System.Exception
		)

		.try
		{
			IL_0000: newobj instance void [System]System.Diagnostics.ProcessStartInfo::.ctor()
			IL_0005: stloc.2
			IL_0006: ldloc.2
			IL_0007: ldstr "netsh"
			IL_000c: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_FileName(string)
			IL_0011: ldloc.2
			IL_0012: ldstr "advfirewall firewall add rule name=\"XuperTV Puente PC {0}\" dir=in action=allow protocol=TCP localport={0}"
			IL_0017: ldc.i4 8787
			IL_001c: box [mscorlib]System.Int32
			IL_0021: call string [mscorlib]System.String::Format(string, object)
			IL_0026: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_Arguments(string)
			IL_002b: ldloc.2
			IL_002c: ldstr "runas"
			IL_0031: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_Verb(string)
			IL_0036: ldloc.2
			IL_0037: ldc.i4.1
			IL_0038: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_UseShellExecute(bool)
			IL_003d: ldloc.2
			IL_003e: ldc.i4.1
			IL_003f: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_WindowStyle(valuetype [System]System.Diagnostics.ProcessWindowStyle)
			IL_0044: ldloc.2
			IL_0045: stloc.0
			IL_0046: ldloc.0
			IL_0047: call class [System]System.Diagnostics.Process [System]System.Diagnostics.Process::Start(class [System]System.Diagnostics.ProcessStartInfo)
			IL_004c: stloc.1
			IL_004d: ldloc.1
			IL_004e: brfalse.s IL_0056

			IL_0050: ldloc.1
			IL_0051: callvirt instance void [System]System.Diagnostics.Process::WaitForExit()

			IL_0056: ldarg.0
			IL_0057: ldstr "Regla de Firewall añadida para TCP "
			IL_005c: ldc.i4 8787
			IL_0061: box [mscorlib]System.Int32
			IL_0066: call string [mscorlib]System.String::Concat(object, object)
			IL_006b: call instance void XuperTvBridge.BridgeForm::Log(string)
			IL_0070: ldstr "Puerto "
			IL_0075: ldc.i4 8787
			IL_007a: box [mscorlib]System.Int32
			IL_007f: ldstr " habilitado en el Firewall de Windows."
			IL_0084: call string [mscorlib]System.String::Concat(object, object, object)
			IL_0089: ldstr "Firewall listo"
			IL_008e: ldc.i4.0
			IL_008f: ldc.i4.s 64
			IL_0091: call valuetype [System.Windows.Forms]System.Windows.Forms.DialogResult [System.Windows.Forms]System.Windows.Forms.MessageBox::Show(string, string, valuetype [System.Windows.Forms]System.Windows.Forms.MessageBoxButtons, valuetype [System.Windows.Forms]System.Windows.Forms.MessageBoxIcon)
			IL_0096: pop
			IL_0097: leave.s IL_00b2
		} // end .try
		catch [mscorlib]System.Exception
		{
			IL_0099: stloc.3
			IL_009a: ldarg.0
			IL_009b: ldstr "Firewall cancelado o falló: "
			IL_00a0: ldloc.3
			IL_00a1: callvirt instance string [mscorlib]System.Exception::get_Message()
			IL_00a6: call string [mscorlib]System.String::Concat(string, string)
			IL_00ab: call instance void XuperTvBridge.BridgeForm::Log(string)
			IL_00b0: leave.s IL_00b2
		} // end handler

		IL_00b2: ret
	} // end of method BridgeForm::BtnFirewall_Click

	.method private hidebysig static 
		string DetectLanIp () cil managed 
	{
		// Method begins at RVA 0x51e8
		// Header size: 12
		// Code size: 216 (0xd8)
		.maxstack 3
		.locals init (
			[0] class [System]System.Net.NetworkInformation.NetworkInterface,
			[1] class [System]System.Net.NetworkInformation.UnicastIPAddressInformation,
			[2] string,
			[3] string,
			[4] class [System]System.Net.NetworkInformation.NetworkInterface[],
			[5] int32,
			[6] class [mscorlib]System.Collections.Generic.IEnumerator`1<class [System]System.Net.NetworkInformation.UnicastIPAddressInformation>
		)

		.try
		{
			IL_0000: call class [System]System.Net.NetworkInformation.NetworkInterface[] [System]System.Net.NetworkInformation.NetworkInterface::GetAllNetworkInterfaces()
			IL_0005: stloc.s 4
			IL_0007: ldc.i4.0
			IL_0008: stloc.s 5
			IL_000a: br IL_00c0
			// loop start (head: IL_00c0)
				IL_000f: ldloc.s 4
				IL_0011: ldloc.s 5
				IL_0013: ldelem.ref
				IL_0014: stloc.0
				IL_0015: ldloc.0
				IL_0016: callvirt instance valuetype [System]System.Net.NetworkInformation.OperationalStatus [System]System.Net.NetworkInformation.NetworkInterface::get_OperationalStatus()
				IL_001b: ldc.i4.1
				IL_001c: bne.un IL_00ba

				IL_0021: ldloc.0
				IL_0022: callvirt instance valuetype [System]System.Net.NetworkInformation.NetworkInterfaceType [System]System.Net.NetworkInformation.NetworkInterface::get_NetworkInterfaceType()
				IL_0027: ldc.i4.s 24
				IL_0029: beq IL_00ba

				IL_002e: ldloc.0
				IL_002f: callvirt instance string [System]System.Net.NetworkInformation.NetworkInterface::get_Description()
				IL_0034: ldstr "Virtual"
				IL_0039: ldc.i4.5
				IL_003a: callvirt instance int32 [mscorlib]System.String::IndexOf(string, valuetype [mscorlib]System.StringComparison)
				IL_003f: ldc.i4.0
				IL_0040: bge.s IL_00ba

				IL_0042: ldloc.0
				IL_0043: callvirt instance class [System]System.Net.NetworkInformation.IPInterfaceProperties [System]System.Net.NetworkInformation.NetworkInterface::GetIPProperties()
				IL_0048: callvirt instance class [System]System.Net.NetworkInformation.UnicastIPAddressInformationCollection [System]System.Net.NetworkInformation.IPInterfaceProperties::get_UnicastAddresses()
				IL_004d: callvirt instance class [mscorlib]System.Collections.Generic.IEnumerator`1<class [System]System.Net.NetworkInformation.UnicastIPAddressInformation> [System]System.Net.NetworkInformation.UnicastIPAddressInformationCollection::GetEnumerator()
				IL_0052: stloc.s 6
				.try
				{
					IL_0054: br.s IL_00a3
					// loop start (head: IL_00a3)
						IL_0056: ldloc.s 6
						IL_0058: callvirt instance !0 class [mscorlib]System.Collections.Generic.IEnumerator`1<class [System]System.Net.NetworkInformation.UnicastIPAddressInformation>::get_Current()
						IL_005d: stloc.1
						IL_005e: ldloc.1
						IL_005f: callvirt instance class [System]System.Net.IPAddress [System]System.Net.NetworkInformation.IPAddressInformation::get_Address()
						IL_0064: callvirt instance valuetype [System]System.Net.Sockets.AddressFamily [System]System.Net.IPAddress::get_AddressFamily()
						IL_0069: ldc.i4.2
						IL_006a: bne.un.s IL_00a3

						IL_006c: ldloc.1
						IL_006d: callvirt instance class [System]System.Net.IPAddress [System]System.Net.NetworkInformation.IPAddressInformation::get_Address()
						IL_0072: callvirt instance string [mscorlib]System.Object::ToString()
						IL_0077: stloc.2
						IL_0078: ldloc.2
						IL_0079: ldstr "192.168."
						IL_007e: callvirt instance bool [mscorlib]System.String::StartsWith(string)
						IL_0083: brtrue.s IL_009f

						IL_0085: ldloc.2
						IL_0086: ldstr "10."
						IL_008b: callvirt instance bool [mscorlib]System.String::StartsWith(string)
						IL_0090: brtrue.s IL_009f

						IL_0092: ldloc.2
						IL_0093: ldstr "172."
						IL_0098: callvirt instance bool [mscorlib]System.String::StartsWith(string)
						IL_009d: brfalse.s IL_00a3

						IL_009f: ldloc.2
						IL_00a0: stloc.3
						IL_00a1: leave.s IL_00d6

						IL_00a3: ldloc.s 6
						IL_00a5: callvirt instance bool [mscorlib]System.Collections.IEnumerator::MoveNext()
						IL_00aa: brtrue.s IL_0056
					// end loop

					IL_00ac: leave.s IL_00ba
				} // end .try
				finally
				{
					IL_00ae: ldloc.s 6
					IL_00b0: brfalse.s IL_00b9

					IL_00b2: ldloc.s 6
					IL_00b4: callvirt instance void [mscorlib]System.IDisposable::Dispose()

					IL_00b9: endfinally
				} // end handler

				IL_00ba: ldloc.s 5
				IL_00bc: ldc.i4.1
				IL_00bd: add
				IL_00be: stloc.s 5

				IL_00c0: ldloc.s 5
				IL_00c2: ldloc.s 4
				IL_00c4: ldlen
				IL_00c5: conv.i4
				IL_00c6: blt IL_000f
			// end loop

			IL_00cb: leave.s IL_00d0
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_00cd: pop
			IL_00ce: leave.s IL_00d0
		} // end handler

		IL_00d0: ldstr "127.0.0.1"
		IL_00d5: ret

		IL_00d6: ldloc.3
		IL_00d7: ret
	} // end of method BridgeForm::DetectLanIp

	.method private hidebysig static 
		string FindFfmpeg () cil managed 
	{
		// Method begins at RVA 0x52e8
		// Header size: 12
		// Code size: 229 (0xe5)
		.maxstack 4
		.locals init (
			[0] string,
			[1] string,
			[2] string,
			[3] string,
			[4] string,
			[5] string[],
			[6] string,
			[7] char[],
			[8] string[],
			[9] int32
		)

		IL_0000: call class [mscorlib]System.AppDomain [mscorlib]System.AppDomain::get_CurrentDomain()
		IL_0005: callvirt instance string [mscorlib]System.AppDomain::get_BaseDirectory()
		IL_000a: ldstr "ffmpeg.exe"
		IL_000f: call string [mscorlib]System.IO.Path::Combine(string, string)
		IL_0014: stloc.0
		IL_0015: ldloc.0
		IL_0016: call bool [mscorlib]System.IO.File::Exists(string)
		IL_001b: brfalse.s IL_001f

		IL_001d: ldloc.0
		IL_001e: ret

		IL_001f: ldstr "PATH"
		IL_0024: call string [mscorlib]System.Environment::GetEnvironmentVariable(string)
		IL_0029: dup
		IL_002a: brtrue.s IL_0032

		IL_002c: pop
		IL_002d: ldstr ""

		IL_0032: stloc.1
		IL_0033: ldloc.1
		IL_0034: ldc.i4.1
		IL_0035: newarr [mscorlib]System.Char
		IL_003a: stloc.s 7
		IL_003c: ldloc.s 7
		IL_003e: ldc.i4.0
		IL_003f: ldc.i4.s 59
		IL_0041: stelem.i2
		IL_0042: ldloc.s 7
		IL_0044: callvirt instance string[] [mscorlib]System.String::Split(char[])
		IL_0049: stloc.s 8
		IL_004b: ldc.i4.0
		IL_004c: stloc.s 9
		IL_004e: br.s IL_0087
		// loop start (head: IL_0087)
			IL_0050: ldloc.s 8
			IL_0052: ldloc.s 9
			IL_0054: ldelem.ref
			IL_0055: stloc.2
			IL_0056: ldloc.2
			IL_0057: call bool [mscorlib]System.String::IsNullOrWhiteSpace(string)
			IL_005c: brtrue.s IL_0081
			.try
			{
				IL_005e: ldloc.2
				IL_005f: callvirt instance string [mscorlib]System.String::Trim()
				IL_0064: ldstr "ffmpeg.exe"
				IL_0069: call string [mscorlib]System.IO.Path::Combine(string, string)
				IL_006e: stloc.3
				IL_006f: ldloc.3
				IL_0070: call bool [mscorlib]System.IO.File::Exists(string)
				IL_0075: brfalse.s IL_007c

				IL_0077: ldloc.3
				IL_0078: stloc.s 6
				IL_007a: leave.s IL_00e2

				IL_007c: leave.s IL_0081
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_007e: pop
				IL_007f: leave.s IL_0081
			} // end handler

			IL_0081: ldloc.s 9
			IL_0083: ldc.i4.1
			IL_0084: add
			IL_0085: stloc.s 9

			IL_0087: ldloc.s 9
			IL_0089: ldloc.s 8
			IL_008b: ldlen
			IL_008c: conv.i4
			IL_008d: blt.s IL_0050
		// end loop
		.try
		{
			IL_008f: ldc.i4.s 28
			IL_0091: call string [mscorlib]System.Environment::GetFolderPath(valuetype [mscorlib]System.Environment/SpecialFolder)
			IL_0096: ldstr "Microsoft\\WinGet\\Packages"
			IL_009b: call string [mscorlib]System.IO.Path::Combine(string, string)
			IL_00a0: stloc.s 4
			IL_00a2: ldloc.s 4
			IL_00a4: call bool [mscorlib]System.IO.Directory::Exists(string)
			IL_00a9: brfalse.s IL_00c9

			IL_00ab: ldloc.s 4
			IL_00ad: ldstr "ffmpeg.exe"
			IL_00b2: ldc.i4.1
			IL_00b3: call string[] [mscorlib]System.IO.Directory::GetFiles(string, string, valuetype [mscorlib]System.IO.SearchOption)
			IL_00b8: stloc.s 5
			IL_00ba: ldloc.s 5
			IL_00bc: ldlen
			IL_00bd: conv.i4
			IL_00be: ldc.i4.0
			IL_00bf: ble.s IL_00c9

			IL_00c1: ldloc.s 5
			IL_00c3: ldc.i4.0
			IL_00c4: ldelem.ref
			IL_00c5: stloc.s 6
			IL_00c7: leave.s IL_00e2

			IL_00c9: leave.s IL_00ce
		} // end .try
		catch [mscorlib]System.Object
		{
			IL_00cb: pop
			IL_00cc: leave.s IL_00ce
		} // end handler

		IL_00ce: ldstr "C:\\ffmpeg\\bin\\ffmpeg.exe"
		IL_00d3: call bool [mscorlib]System.IO.File::Exists(string)
		IL_00d8: brfalse.s IL_00e0

		IL_00da: ldstr "C:\\ffmpeg\\bin\\ffmpeg.exe"
		IL_00df: ret

		IL_00e0: ldnull
		IL_00e1: ret

		IL_00e2: ldloc.s 6
		IL_00e4: ret
	} // end of method BridgeForm::FindFfmpeg

	.method private hidebysig static 
		string DetectEncoder (
			string exe
		) cil managed 
	{
		// Method begins at RVA 0x53f8
		// Header size: 12
		// Code size: 191 (0xbf)
		.maxstack 4
		.locals init (
			[0] string,
			[1] class [System]System.Diagnostics.ProcessStartInfo,
			[2] class [System]System.Diagnostics.Process,
			[3] class [System]System.Diagnostics.ProcessStartInfo,
			[4] string,
			[5] string[],
			[6] string[],
			[7] int32
		)

		IL_0000: ldc.i4.3
		IL_0001: newarr [mscorlib]System.String
		IL_0006: stloc.s 5
		IL_0008: ldloc.s 5
		IL_000a: ldc.i4.0
		IL_000b: ldstr "h264_qsv"
		IL_0010: stelem.ref
		IL_0011: ldloc.s 5
		IL_0013: ldc.i4.1
		IL_0014: ldstr "h264_nvenc"
		IL_0019: stelem.ref
		IL_001a: ldloc.s 5
		IL_001c: ldc.i4.2
		IL_001d: ldstr "h264_amf"
		IL_0022: stelem.ref
		IL_0023: ldloc.s 5
		IL_0025: stloc.s 6
		IL_0027: ldc.i4.0
		IL_0028: stloc.s 7
		IL_002a: br.s IL_00ab
		// loop start (head: IL_00ab)
			IL_002c: ldloc.s 6
			IL_002e: ldloc.s 7
			IL_0030: ldelem.ref
			IL_0031: stloc.0
			.try
			{
				IL_0032: newobj instance void [System]System.Diagnostics.ProcessStartInfo::.ctor()
				IL_0037: stloc.3
				IL_0038: ldloc.3
				IL_0039: ldarg.0
				IL_003a: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_FileName(string)
				IL_003f: ldloc.3
				IL_0040: ldstr "-hide_banner -y -f lavfi -i color=c=black:s=128x72:r=24:d=0.2 -c:v "
				IL_0045: ldloc.0
				IL_0046: ldstr " -f null -"
				IL_004b: call string [mscorlib]System.String::Concat(string, string, string)
				IL_0050: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_Arguments(string)
				IL_0055: ldloc.3
				IL_0056: ldc.i4.0
				IL_0057: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_UseShellExecute(bool)
				IL_005c: ldloc.3
				IL_005d: ldc.i4.1
				IL_005e: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_RedirectStandardError(bool)
				IL_0063: ldloc.3
				IL_0064: ldc.i4.1
				IL_0065: callvirt instance void [System]System.Diagnostics.ProcessStartInfo::set_CreateNoWindow(bool)
				IL_006a: ldloc.3
				IL_006b: stloc.1
				IL_006c: ldloc.1
				IL_006d: call class [System]System.Diagnostics.Process [System]System.Diagnostics.Process::Start(class [System]System.Diagnostics.ProcessStartInfo)
				IL_0072: stloc.2
				.try
				{
					IL_0073: ldloc.2
					IL_0074: ldc.i4 3500
					IL_0079: callvirt instance bool [System]System.Diagnostics.Process::WaitForExit(int32)
					IL_007e: pop
					IL_007f: ldloc.2
					IL_0080: callvirt instance bool [System]System.Diagnostics.Process::get_HasExited()
					IL_0085: brfalse.s IL_0094

					IL_0087: ldloc.2
					IL_0088: callvirt instance int32 [System]System.Diagnostics.Process::get_ExitCode()
					IL_008d: brtrue.s IL_0094

					IL_008f: ldloc.0
					IL_0090: stloc.s 4
					IL_0092: leave.s IL_00bc

					IL_0094: leave.s IL_00a0
				} // end .try
				finally
				{
					IL_0096: ldloc.2
					IL_0097: brfalse.s IL_009f

					IL_0099: ldloc.2
					IL_009a: callvirt instance void [mscorlib]System.IDisposable::Dispose()

					IL_009f: endfinally
				} // end handler

				IL_00a0: leave.s IL_00a5
			} // end .try
			catch [mscorlib]System.Object
			{
				IL_00a2: pop
				IL_00a3: leave.s IL_00a5
			} // end handler

			IL_00a5: ldloc.s 7
			IL_00a7: ldc.i4.1
			IL_00a8: add
			IL_00a9: stloc.s 7

			IL_00ab: ldloc.s 7
			IL_00ad: ldloc.s 6
			IL_00af: ldlen
			IL_00b0: conv.i4
			IL_00b1: blt IL_002c
		// end loop

		IL_00b6: ldstr "libx264"
		IL_00bb: ret

		IL_00bc: ldloc.s 4
		IL_00be: ret
	} // end of method BridgeForm::DetectEncoder

	.method private hidebysig 
		instance void SetStreamLabel (
			string text
		) cil managed 
	{
		// Method begins at RVA 0x5500
		// Header size: 12
		// Code size: 73 (0x49)
		.maxstack 3
		.locals init (
			[0] class [mscorlib]System.Action,
			[1] class XuperTvBridge.BridgeForm/'<>c__DisplayClass39'
		)

		IL_0000: ldnull
		IL_0001: stloc.0
		IL_0002: newobj instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass39'::.ctor()
		IL_0007: stloc.1
		IL_0008: ldloc.1
		IL_0009: ldarg.1
		IL_000a: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass39'::text
		IL_000f: ldloc.1
		IL_0010: ldarg.0
		IL_0011: stfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass39'::'<>4__this'
		IL_0016: ldarg.0
		IL_0017: call instance bool [System.Windows.Forms]System.Windows.Forms.Control::get_InvokeRequired()
		IL_001c: brfalse.s IL_0037

		IL_001e: ldarg.0
		IL_001f: ldloc.0
		IL_0020: brtrue.s IL_002f

		IL_0022: ldloc.1
		IL_0023: ldftn instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass39'::'<SetStreamLabel>b__37'()
		IL_0029: newobj instance void [mscorlib]System.Action::.ctor(object, native int)
		IL_002e: stloc.0

		IL_002f: ldloc.0
		IL_0030: call instance class [mscorlib]System.IAsyncResult [System.Windows.Forms]System.Windows.Forms.Control::BeginInvoke(class [mscorlib]System.Delegate)
		IL_0035: pop
		IL_0036: ret

		IL_0037: ldarg.0
		IL_0038: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStream
		IL_003d: ldloc.1
		IL_003e: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass39'::text
		IL_0043: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_0048: ret
	} // end of method BridgeForm::SetStreamLabel

	.method private hidebysig 
		instance void Log (
			string msg
		) cil managed 
	{
		// Method begins at RVA 0x5570
		// Header size: 12
		// Code size: 88 (0x58)
		.maxstack 4
		.locals init (
			[0] class [mscorlib]System.Action,
			[1] class XuperTvBridge.BridgeForm/'<>c__DisplayClass3d'
		)

		IL_0000: ldnull
		IL_0001: stloc.0
		IL_0002: newobj instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass3d'::.ctor()
		IL_0007: stloc.1
		IL_0008: ldloc.1
		IL_0009: ldarg.0
		IL_000a: stfld class XuperTvBridge.BridgeForm XuperTvBridge.BridgeForm/'<>c__DisplayClass3d'::'<>4__this'
		IL_000f: ldloc.1
		IL_0010: ldstr "[{0:HH:mm:ss}] {1}"
		IL_0015: call valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::get_Now()
		IL_001a: box [mscorlib]System.DateTime
		IL_001f: ldarg.1
		IL_0020: call string [mscorlib]System.String::Format(string, object, object)
		IL_0025: stfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass3d'::line
		IL_002a: ldarg.0
		IL_002b: call instance bool [System.Windows.Forms]System.Windows.Forms.Control::get_InvokeRequired()
		IL_0030: brfalse.s IL_004b

		IL_0032: ldarg.0
		IL_0033: ldloc.0
		IL_0034: brtrue.s IL_0043

		IL_0036: ldloc.1
		IL_0037: ldftn instance void XuperTvBridge.BridgeForm/'<>c__DisplayClass3d'::'<Log>b__3b'()
		IL_003d: newobj instance void [mscorlib]System.Action::.ctor(object, native int)
		IL_0042: stloc.0

		IL_0043: ldloc.0
		IL_0044: call instance class [mscorlib]System.IAsyncResult [System.Windows.Forms]System.Windows.Forms.Control::BeginInvoke(class [mscorlib]System.Delegate)
		IL_0049: pop
		IL_004a: ret

		IL_004b: ldarg.0
		IL_004c: ldloc.1
		IL_004d: ldfld string XuperTvBridge.BridgeForm/'<>c__DisplayClass3d'::line
		IL_0052: call instance void XuperTvBridge.BridgeForm::AppendLog(string)
		IL_0057: ret
	} // end of method BridgeForm::Log

	.method private hidebysig 
		instance void AppendLog (
			string line
		) cil managed 
	{
		// Method begins at RVA 0x55d4
		// Header size: 1
		// Code size: 43 (0x2b)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld class [System.Windows.Forms]System.Windows.Forms.TextBox XuperTvBridge.BridgeForm::txtLog
		IL_0006: callvirt instance int32 [System.Windows.Forms]System.Windows.Forms.TextBoxBase::get_TextLength()
		IL_000b: ldc.i4.0
		IL_000c: ble.s IL_001e

		IL_000e: ldarg.0
		IL_000f: ldfld class [System.Windows.Forms]System.Windows.Forms.TextBox XuperTvBridge.BridgeForm::txtLog
		IL_0014: ldstr "\r\n"
		IL_0019: callvirt instance void [System.Windows.Forms]System.Windows.Forms.TextBoxBase::AppendText(string)

		IL_001e: ldarg.0
		IL_001f: ldfld class [System.Windows.Forms]System.Windows.Forms.TextBox XuperTvBridge.BridgeForm::txtLog
		IL_0024: ldarg.1
		IL_0025: callvirt instance void [System.Windows.Forms]System.Windows.Forms.TextBoxBase::AppendText(string)
		IL_002a: ret
	} // end of method BridgeForm::AppendLog

	.method private hidebysig 
		instance void '<.ctor>b__0' (
			object s,
			class [mscorlib]System.EventArgs e
		) cil managed 
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2067
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: call instance void XuperTvBridge.BridgeForm::BeginSetup()
		IL_0006: ret
	} // end of method BridgeForm::'<.ctor>b__0'

	.method private hidebysig 
		instance void '<.ctor>b__1' (
			object s,
			class [System.Windows.Forms]System.Windows.Forms.FormClosingEventArgs e
		) cil managed 
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x206f
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: call instance void XuperTvBridge.BridgeForm::ShutdownAll()
		IL_0006: ret
	} // end of method BridgeForm::'<.ctor>b__1'

	.method private hidebysig 
		instance void '<InitializeUi>b__e' (
			object s,
			class [mscorlib]System.EventArgs e
		) cil managed 
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x20fa
		// Header size: 1
		// Code size: 24 (0x18)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: volatile.
		IL_0003: ldfld bool modreq([mscorlib]System.Runtime.CompilerServices.IsVolatile) XuperTvBridge.BridgeForm::running
		IL_0008: brfalse.s IL_0011

		IL_000a: ldarg.0
		IL_000b: call instance void XuperTvBridge.BridgeForm::StopServer()
		IL_0010: ret

		IL_0011: ldarg.0
		IL_0012: call instance void XuperTvBridge.BridgeForm::StartServer()
		IL_0017: ret
	} // end of method BridgeForm::'<InitializeUi>b__e'

	.method private hidebysig 
		instance void '<InitializeUi>b__f' (
			object s,
			class [mscorlib]System.EventArgs e
		) cil managed 
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2113
		// Header size: 1
		// Code size: 18 (0x12)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: call instance void XuperTvBridge.BridgeForm::KillActiveStream()
		IL_0006: ldarg.0
		IL_0007: ldstr "Transmisión activa: detenida"
		IL_000c: call instance void XuperTvBridge.BridgeForm::SetStreamLabel(string)
		IL_0011: ret
	} // end of method BridgeForm::'<InitializeUi>b__f'

	.method private hidebysig 
		instance void '<BeginSetup>b__11' (
			object _
		) cil managed 
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2758
		// Header size: 12
		// Code size: 77 (0x4d)
		.maxstack 3

		IL_0000: ldarg.0
		IL_0001: call string XuperTvBridge.BridgeForm::DetectLanIp()
		IL_0006: stfld string XuperTvBridge.BridgeForm::localIp
		IL_000b: ldarg.0
		IL_000c: call string XuperTvBridge.BridgeForm::FindFfmpeg()
		IL_0011: stfld string XuperTvBridge.BridgeForm::ffmpegPath
		IL_0016: ldarg.0
		IL_0017: ldfld string XuperTvBridge.BridgeForm::ffmpegPath
		IL_001c: call bool [mscorlib]System.String::IsNullOrEmpty(string)
		IL_0021: brtrue.s IL_0034

		IL_0023: ldarg.0
		IL_0024: ldarg.0
		IL_0025: ldfld string XuperTvBridge.BridgeForm::ffmpegPath
		IL_002a: call string XuperTvBridge.BridgeForm::DetectEncoder(string)
		IL_002f: stfld string XuperTvBridge.BridgeForm::encoderName

		IL_0034: call void XuperTvBridge.BridgeForm::CleanupOldTempDirs()
		IL_0039: ldarg.0
		IL_003a: ldarg.0
		IL_003b: ldftn instance void XuperTvBridge.BridgeForm::'<BeginSetup>b__12'()
		IL_0041: newobj instance void [mscorlib]System.Action::.ctor(object, native int)
		IL_0046: call instance class [mscorlib]System.IAsyncResult [System.Windows.Forms]System.Windows.Forms.Control::BeginInvoke(class [mscorlib]System.Delegate)
		IL_004b: pop
		IL_004c: ret
	} // end of method BridgeForm::'<BeginSetup>b__11'

	.method private hidebysig 
		instance void '<BeginSetup>b__12' () cil managed 
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2688
		// Header size: 12
		// Code size: 196 (0xc4)
		.maxstack 4

		IL_0000: ldarg.0
		IL_0001: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblIpPort
		IL_0006: ldstr "Dirección para el Roku:  {0}:{1}"
		IL_000b: ldarg.0
		IL_000c: ldfld string XuperTvBridge.BridgeForm::localIp
		IL_0011: ldc.i4 8787
		IL_0016: box [mscorlib]System.Int32
		IL_001b: call string [mscorlib]System.String::Format(string, object, object)
		IL_0020: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_0025: ldarg.0
		IL_0026: ldfld string XuperTvBridge.BridgeForm::ffmpegPath
		IL_002b: call bool [mscorlib]System.String::IsNullOrEmpty(string)
		IL_0030: brfalse.s IL_006e

		IL_0032: ldarg.0
		IL_0033: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
		IL_0038: ldstr "No se encontró ffmpeg.exe"
		IL_003d: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_0042: ldarg.0
		IL_0043: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblStatus
		IL_0048: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::ErrorRed
		IL_004d: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_0052: ldarg.0
		IL_0053: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblEncoder
		IL_0058: ldstr "Instala FFmpeg o coloca ffmpeg.exe junto a este programa."
		IL_005d: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_0062: ldarg.0
		IL_0063: ldstr "ERROR: ffmpeg.exe no encontrado."
		IL_0068: call instance void XuperTvBridge.BridgeForm::Log(string)
		IL_006d: ret

		IL_006e: ldarg.0
		IL_006f: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblEncoder
		IL_0074: ldstr "Codificador activo: {0}  ({1})"
		IL_0079: ldarg.0
		IL_007a: ldfld string XuperTvBridge.BridgeForm::encoderName
		IL_007f: ldarg.0
		IL_0080: ldfld string XuperTvBridge.BridgeForm::ffmpegPath
		IL_0085: call string [mscorlib]System.IO.Path::GetFileName(string)
		IL_008a: call string [mscorlib]System.String::Format(string, object, object)
		IL_008f: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_Text(string)
		IL_0094: ldarg.0
		IL_0095: ldfld class [System.Windows.Forms]System.Windows.Forms.Label XuperTvBridge.BridgeForm::lblEncoder
		IL_009a: ldarg.0
		IL_009b: ldfld string XuperTvBridge.BridgeForm::encoderName
		IL_00a0: ldstr "h264_qsv"
		IL_00a5: call bool [mscorlib]System.String::op_Equality(string, string)
		IL_00aa: brtrue.s IL_00b3

		IL_00ac: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::TextMuted
		IL_00b1: br.s IL_00b8

		IL_00b3: ldsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::SuccessGreen

		IL_00b8: callvirt instance void [System.Windows.Forms]System.Windows.Forms.Control::set_ForeColor(valuetype [System.Drawing]System.Drawing.Color)
		IL_00bd: ldarg.0
		IL_00be: call instance void XuperTvBridge.BridgeForm::StartServer()
		IL_00c3: ret
	} // end of method BridgeForm::'<BeginSetup>b__12'

	.method private hidebysig static 
		int32 '<ProbeAudioTracks>b__1e' (
			class XuperTvBridge.BridgeForm/AudioTrackInfo a,
			class XuperTvBridge.BridgeForm/AudioTrackInfo b
		) cil managed 
	{
		.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x3bd4
		// Header size: 12
		// Code size: 41 (0x29)
		.maxstack 2
		.locals init (
			[0] int32
		)

		IL_0000: ldarg.0
		IL_0001: ldflda int32 XuperTvBridge.BridgeForm/AudioTrackInfo::Priority
		IL_0006: ldarg.1
		IL_0007: ldfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::Priority
		IL_000c: call instance int32 [mscorlib]System.Int32::CompareTo(int32)
		IL_0011: stloc.0
		IL_0012: ldloc.0
		IL_0013: brtrue.s IL_0027

		IL_0015: ldarg.0
		IL_0016: ldflda int32 XuperTvBridge.BridgeForm/AudioTrackInfo::SrcAudioIndex
		IL_001b: ldarg.1
		IL_001c: ldfld int32 XuperTvBridge.BridgeForm/AudioTrackInfo::SrcAudioIndex
		IL_0021: call instance int32 [mscorlib]System.Int32::CompareTo(int32)
		IL_0026: ret

		IL_0027: ldloc.0
		IL_0028: ret
	} // end of method BridgeForm::'<ProbeAudioTracks>b__1e'

	.method private hidebysig specialname rtspecialname static 
		void .cctor () cil managed 
	{
		// Method begins at RVA 0x5600
		// Header size: 12
		// Code size: 183 (0xb7)
		.maxstack 3

		IL_0000: ldc.i4.8
		IL_0001: ldc.i4.s 14
		IL_0003: ldc.i4.s 30
		IL_0005: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_000a: stsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::BgDark
		IL_000f: ldc.i4.s 15
		IL_0011: ldc.i4.s 25
		IL_0013: ldc.i4.s 48
		IL_0015: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_001a: stsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::CardBg
		IL_001f: ldc.i4.s 22
		IL_0021: ldc.i4.s 36
		IL_0023: ldc.i4.s 68
		IL_0025: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_002a: stsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::InputBg
		IL_002f: ldc.i4.s 14
		IL_0031: ldc.i4 165
		IL_0036: ldc.i4 233
		IL_003b: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_0040: stsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::AccentBlue
		IL_0045: ldc.i4.s 52
		IL_0047: ldc.i4 211
		IL_004c: ldc.i4 153
		IL_0051: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_0056: stsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::SuccessGreen
		IL_005b: ldc.i4 255
		IL_0060: ldc.i4 200
		IL_0065: ldc.i4.s 61
		IL_0067: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_006c: stsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::WarnGold
		IL_0071: ldc.i4 255
		IL_0076: ldc.i4.s 90
		IL_0078: ldc.i4.s 110
		IL_007a: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_007f: stsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::ErrorRed
		IL_0084: ldc.i4 248
		IL_0089: ldc.i4 250
		IL_008e: ldc.i4 252
		IL_0093: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_0098: stsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::TextLight
		IL_009d: ldc.i4 148
		IL_00a2: ldc.i4 163
		IL_00a7: ldc.i4 184
		IL_00ac: call valuetype [System.Drawing]System.Drawing.Color [System.Drawing]System.Drawing.Color::FromArgb(int32, int32, int32)
		IL_00b1: stsfld valuetype [System.Drawing]System.Drawing.Color XuperTvBridge.BridgeForm::TextMuted
		IL_00b6: ret
	} // end of method BridgeForm::.cctor

} // end of class XuperTvBridge.BridgeForm

.class private auto ansi sealed beforefieldinit '<>f__AnonymousType0`5'<'<ok>j__TPar', '<name>j__TPar', '<encoder>j__TPar', '<ip>j__TPar', '<port>j__TPar'>
	extends [mscorlib]System.Object
{
	.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
		01 00 00 00
	)
	// Fields
	.field private initonly !'<ok>j__TPar' '<ok>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)
	.field private initonly !'<name>j__TPar' '<name>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)
	.field private initonly !'<encoder>j__TPar' '<encoder>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)
	.field private initonly !'<ip>j__TPar' '<ip>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)
	.field private initonly !'<port>j__TPar' '<port>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)

	// Methods
	.method public hidebysig specialname rtspecialname 
		instance void .ctor (
			!'<ok>j__TPar' ok,
			!'<name>j__TPar' name,
			!'<encoder>j__TPar' encoder,
			!'<ip>j__TPar' ip,
			!'<port>j__TPar' port
		) cil managed 
	{
		.custom instance void [mscorlib]System.Diagnostics.DebuggerHiddenAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2aa0
		// Header size: 1
		// Code size: 44 (0x2c)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: call instance void [mscorlib]System.Object::.ctor()
		IL_0006: ldarg.0
		IL_0007: ldarg.1
		IL_0008: stfld !0 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ok>i__Field'
		IL_000d: ldarg.0
		IL_000e: ldarg.2
		IL_000f: stfld !1 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<name>i__Field'
		IL_0014: ldarg.0
		IL_0015: ldarg.3
		IL_0016: stfld !2 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<encoder>i__Field'
		IL_001b: ldarg.0
		IL_001c: ldarg.s ip
		IL_001e: stfld !3 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ip>i__Field'
		IL_0023: ldarg.0
		IL_0024: ldarg.s port
		IL_0026: stfld !4 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<port>i__Field'
		IL_002b: ret
	} // end of method '<>f__AnonymousType0`5'::.ctor

	.method public hidebysig specialname 
		instance !'<ok>j__TPar' get_ok () cil managed 
	{
		// Method begins at RVA 0x2acd
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !0 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ok>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType0`5'::get_ok

	.method public hidebysig specialname 
		instance !'<name>j__TPar' get_name () cil managed 
	{
		// Method begins at RVA 0x2ad5
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !1 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<name>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType0`5'::get_name

	.method public hidebysig specialname 
		instance !'<encoder>j__TPar' get_encoder () cil managed 
	{
		// Method begins at RVA 0x2add
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !2 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<encoder>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType0`5'::get_encoder

	.method public hidebysig specialname 
		instance !'<ip>j__TPar' get_ip () cil managed 
	{
		// Method begins at RVA 0x2ae5
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !3 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ip>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType0`5'::get_ip

	.method public hidebysig specialname 
		instance !'<port>j__TPar' get_port () cil managed 
	{
		// Method begins at RVA 0x2aed
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !4 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<port>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType0`5'::get_port

	.method public hidebysig virtual 
		instance string ToString () cil managed 
	{
		.custom instance void [mscorlib]System.Diagnostics.DebuggerHiddenAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2af8
		// Header size: 12
		// Code size: 175 (0xaf)
		.maxstack 2
		.locals init (
			[0] class [mscorlib]System.Text.StringBuilder
		)

		IL_0000: newobj instance void [mscorlib]System.Text.StringBuilder::.ctor()
		IL_0005: stloc.0
		IL_0006: ldloc.0
		IL_0007: ldstr "{ ok = "
		IL_000c: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_0011: pop
		IL_0012: ldloc.0
		IL_0013: ldarg.0
		IL_0014: ldfld !0 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ok>i__Field'
		IL_0019: box !'<ok>j__TPar'
		IL_001e: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_0023: pop
		IL_0024: ldloc.0
		IL_0025: ldstr ", name = "
		IL_002a: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_002f: pop
		IL_0030: ldloc.0
		IL_0031: ldarg.0
		IL_0032: ldfld !1 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<name>i__Field'
		IL_0037: box !'<name>j__TPar'
		IL_003c: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_0041: pop
		IL_0042: ldloc.0
		IL_0043: ldstr ", encoder = "
		IL_0048: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_004d: pop
		IL_004e: ldloc.0
		IL_004f: ldarg.0
		IL_0050: ldfld !2 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<encoder>i__Field'
		IL_0055: box !'<encoder>j__TPar'
		IL_005a: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_005f: pop
		IL_0060: ldloc.0
		IL_0061: ldstr ", ip = "
		IL_0066: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_006b: pop
		IL_006c: ldloc.0
		IL_006d: ldarg.0
		IL_006e: ldfld !3 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ip>i__Field'
		IL_0073: box !'<ip>j__TPar'
		IL_0078: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_007d: pop
		IL_007e: ldloc.0
		IL_007f: ldstr ", port = "
		IL_0084: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_0089: pop
		IL_008a: ldloc.0
		IL_008b: ldarg.0
		IL_008c: ldfld !4 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<port>i__Field'
		IL_0091: box !'<port>j__TPar'
		IL_0096: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_009b: pop
		IL_009c: ldloc.0
		IL_009d: ldstr " }"
		IL_00a2: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_00a7: pop
		IL_00a8: ldloc.0
		IL_00a9: callvirt instance string [mscorlib]System.Object::ToString()
		IL_00ae: ret
	} // end of method '<>f__AnonymousType0`5'::ToString

	.method public hidebysig virtual 
		instance bool Equals (
			object 'value'
		) cil managed 
	{
		.custom instance void [mscorlib]System.Diagnostics.DebuggerHiddenAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2bb4
		// Header size: 12
		// Code size: 131 (0x83)
		.maxstack 3
		.locals init (
			[0] class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>
		)

		IL_0000: ldarg.1
		IL_0001: isinst class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>
		IL_0006: stloc.0
		IL_0007: ldloc.0
		IL_0008: brfalse.s IL_0081

		IL_000a: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ok>j__TPar'>::get_Default()
		IL_000f: ldarg.0
		IL_0010: ldfld !0 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ok>i__Field'
		IL_0015: ldloc.0
		IL_0016: ldfld !0 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ok>i__Field'
		IL_001b: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ok>j__TPar'>::Equals(!0, !0)
		IL_0020: brfalse.s IL_0081

		IL_0022: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<name>j__TPar'>::get_Default()
		IL_0027: ldarg.0
		IL_0028: ldfld !1 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<name>i__Field'
		IL_002d: ldloc.0
		IL_002e: ldfld !1 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<name>i__Field'
		IL_0033: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<name>j__TPar'>::Equals(!0, !0)
		IL_0038: brfalse.s IL_0081

		IL_003a: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<encoder>j__TPar'>::get_Default()
		IL_003f: ldarg.0
		IL_0040: ldfld !2 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<encoder>i__Field'
		IL_0045: ldloc.0
		IL_0046: ldfld !2 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<encoder>i__Field'
		IL_004b: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<encoder>j__TPar'>::Equals(!0, !0)
		IL_0050: brfalse.s IL_0081

		IL_0052: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ip>j__TPar'>::get_Default()
		IL_0057: ldarg.0
		IL_0058: ldfld !3 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ip>i__Field'
		IL_005d: ldloc.0
		IL_005e: ldfld !3 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ip>i__Field'
		IL_0063: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ip>j__TPar'>::Equals(!0, !0)
		IL_0068: brfalse.s IL_0081

		IL_006a: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<port>j__TPar'>::get_Default()
		IL_006f: ldarg.0
		IL_0070: ldfld !4 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<port>i__Field'
		IL_0075: ldloc.0
		IL_0076: ldfld !4 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<port>i__Field'
		IL_007b: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<port>j__TPar'>::Equals(!0, !0)
		IL_0080: ret

		IL_0081: ldc.i4.0
		IL_0082: ret
	} // end of method '<>f__AnonymousType0`5'::Equals

	.method public hidebysig virtual 
		instance int32 GetHashCode () cil managed 
	{
		.custom instance void [mscorlib]System.Diagnostics.DebuggerHiddenAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2c44
		// Header size: 12
		// Code size: 133 (0x85)
		.maxstack 3
		.locals init (
			[0] int32
		)

		IL_0000: ldc.i4 1056005307
		IL_0005: stloc.0
		IL_0006: ldc.i4 -1521134295
		IL_000b: ldloc.0
		IL_000c: mul
		IL_000d: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ok>j__TPar'>::get_Default()
		IL_0012: ldarg.0
		IL_0013: ldfld !0 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ok>i__Field'
		IL_0018: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ok>j__TPar'>::GetHashCode(!0)
		IL_001d: add
		IL_001e: stloc.0
		IL_001f: ldc.i4 -1521134295
		IL_0024: ldloc.0
		IL_0025: mul
		IL_0026: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<name>j__TPar'>::get_Default()
		IL_002b: ldarg.0
		IL_002c: ldfld !1 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<name>i__Field'
		IL_0031: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<name>j__TPar'>::GetHashCode(!0)
		IL_0036: add
		IL_0037: stloc.0
		IL_0038: ldc.i4 -1521134295
		IL_003d: ldloc.0
		IL_003e: mul
		IL_003f: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<encoder>j__TPar'>::get_Default()
		IL_0044: ldarg.0
		IL_0045: ldfld !2 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<encoder>i__Field'
		IL_004a: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<encoder>j__TPar'>::GetHashCode(!0)
		IL_004f: add
		IL_0050: stloc.0
		IL_0051: ldc.i4 -1521134295
		IL_0056: ldloc.0
		IL_0057: mul
		IL_0058: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ip>j__TPar'>::get_Default()
		IL_005d: ldarg.0
		IL_005e: ldfld !3 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<ip>i__Field'
		IL_0063: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ip>j__TPar'>::GetHashCode(!0)
		IL_0068: add
		IL_0069: stloc.0
		IL_006a: ldc.i4 -1521134295
		IL_006f: ldloc.0
		IL_0070: mul
		IL_0071: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<port>j__TPar'>::get_Default()
		IL_0076: ldarg.0
		IL_0077: ldfld !4 class '<>f__AnonymousType0`5'<!'<ok>j__TPar', !'<name>j__TPar', !'<encoder>j__TPar', !'<ip>j__TPar', !'<port>j__TPar'>::'<port>i__Field'
		IL_007c: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<port>j__TPar'>::GetHashCode(!0)
		IL_0081: add
		IL_0082: stloc.0
		IL_0083: ldloc.0
		IL_0084: ret
	} // end of method '<>f__AnonymousType0`5'::GetHashCode

	// Properties
	.property instance !'<ok>j__TPar' ok()
	{
		.get instance !0 '<>f__AnonymousType0`5'::get_ok()
	}
	.property instance !'<name>j__TPar' name()
	{
		.get instance !1 '<>f__AnonymousType0`5'::get_name()
	}
	.property instance !'<encoder>j__TPar' encoder()
	{
		.get instance !2 '<>f__AnonymousType0`5'::get_encoder()
	}
	.property instance !'<ip>j__TPar' ip()
	{
		.get instance !3 '<>f__AnonymousType0`5'::get_ip()
	}
	.property instance !'<port>j__TPar' port()
	{
		.get instance !4 '<>f__AnonymousType0`5'::get_port()
	}

} // end of class <>f__AnonymousType0`5

.class private auto ansi sealed beforefieldinit '<>f__AnonymousType1`5'<'<ok>j__TPar', '<sid>j__TPar', '<playUrl>j__TPar', '<encoder>j__TPar', '<audioCount>j__TPar'>
	extends [mscorlib]System.Object
{
	.custom instance void [mscorlib]System.Runtime.CompilerServices.CompilerGeneratedAttribute::.ctor() = (
		01 00 00 00
	)
	// Fields
	.field private initonly !'<ok>j__TPar' '<ok>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)
	.field private initonly !'<sid>j__TPar' '<sid>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)
	.field private initonly !'<playUrl>j__TPar' '<playUrl>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)
	.field private initonly !'<encoder>j__TPar' '<encoder>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)
	.field private initonly !'<audioCount>j__TPar' '<audioCount>i__Field'
	.custom instance void [mscorlib]System.Diagnostics.DebuggerBrowsableAttribute::.ctor(valuetype [mscorlib]System.Diagnostics.DebuggerBrowsableState) = (
		01 00 00 00 00 00 00 00
	)

	// Methods
	.method public hidebysig specialname rtspecialname 
		instance void .ctor (
			!'<ok>j__TPar' ok,
			!'<sid>j__TPar' sid,
			!'<playUrl>j__TPar' playUrl,
			!'<encoder>j__TPar' encoder,
			!'<audioCount>j__TPar' audioCount
		) cil managed 
	{
		.custom instance void [mscorlib]System.Diagnostics.DebuggerHiddenAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2ee8
		// Header size: 1
		// Code size: 44 (0x2c)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: call instance void [mscorlib]System.Object::.ctor()
		IL_0006: ldarg.0
		IL_0007: ldarg.1
		IL_0008: stfld !0 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<ok>i__Field'
		IL_000d: ldarg.0
		IL_000e: ldarg.2
		IL_000f: stfld !1 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<sid>i__Field'
		IL_0014: ldarg.0
		IL_0015: ldarg.3
		IL_0016: stfld !2 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<playUrl>i__Field'
		IL_001b: ldarg.0
		IL_001c: ldarg.s encoder
		IL_001e: stfld !3 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<encoder>i__Field'
		IL_0023: ldarg.0
		IL_0024: ldarg.s audioCount
		IL_0026: stfld !4 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<audioCount>i__Field'
		IL_002b: ret
	} // end of method '<>f__AnonymousType1`5'::.ctor

	.method public hidebysig specialname 
		instance !'<ok>j__TPar' get_ok () cil managed 
	{
		// Method begins at RVA 0x2f15
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !0 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<ok>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType1`5'::get_ok

	.method public hidebysig specialname 
		instance !'<sid>j__TPar' get_sid () cil managed 
	{
		// Method begins at RVA 0x2f1d
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !1 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<sid>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType1`5'::get_sid

	.method public hidebysig specialname 
		instance !'<playUrl>j__TPar' get_playUrl () cil managed 
	{
		// Method begins at RVA 0x2f25
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !2 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<playUrl>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType1`5'::get_playUrl

	.method public hidebysig specialname 
		instance !'<encoder>j__TPar' get_encoder () cil managed 
	{
		// Method begins at RVA 0x2f2d
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !3 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<encoder>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType1`5'::get_encoder

	.method public hidebysig specialname 
		instance !'<audioCount>j__TPar' get_audioCount () cil managed 
	{
		// Method begins at RVA 0x2f35
		// Header size: 1
		// Code size: 7 (0x7)
		.maxstack 8

		IL_0000: ldarg.0
		IL_0001: ldfld !4 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<audioCount>i__Field'
		IL_0006: ret
	} // end of method '<>f__AnonymousType1`5'::get_audioCount

	.method public hidebysig virtual 
		instance string ToString () cil managed 
	{
		.custom instance void [mscorlib]System.Diagnostics.DebuggerHiddenAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2f40
		// Header size: 12
		// Code size: 175 (0xaf)
		.maxstack 2
		.locals init (
			[0] class [mscorlib]System.Text.StringBuilder
		)

		IL_0000: newobj instance void [mscorlib]System.Text.StringBuilder::.ctor()
		IL_0005: stloc.0
		IL_0006: ldloc.0
		IL_0007: ldstr "{ ok = "
		IL_000c: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_0011: pop
		IL_0012: ldloc.0
		IL_0013: ldarg.0
		IL_0014: ldfld !0 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<ok>i__Field'
		IL_0019: box !'<ok>j__TPar'
		IL_001e: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_0023: pop
		IL_0024: ldloc.0
		IL_0025: ldstr ", sid = "
		IL_002a: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_002f: pop
		IL_0030: ldloc.0
		IL_0031: ldarg.0
		IL_0032: ldfld !1 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<sid>i__Field'
		IL_0037: box !'<sid>j__TPar'
		IL_003c: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_0041: pop
		IL_0042: ldloc.0
		IL_0043: ldstr ", playUrl = "
		IL_0048: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_004d: pop
		IL_004e: ldloc.0
		IL_004f: ldarg.0
		IL_0050: ldfld !2 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<playUrl>i__Field'
		IL_0055: box !'<playUrl>j__TPar'
		IL_005a: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_005f: pop
		IL_0060: ldloc.0
		IL_0061: ldstr ", encoder = "
		IL_0066: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_006b: pop
		IL_006c: ldloc.0
		IL_006d: ldarg.0
		IL_006e: ldfld !3 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<encoder>i__Field'
		IL_0073: box !'<encoder>j__TPar'
		IL_0078: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_007d: pop
		IL_007e: ldloc.0
		IL_007f: ldstr ", audioCount = "
		IL_0084: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_0089: pop
		IL_008a: ldloc.0
		IL_008b: ldarg.0
		IL_008c: ldfld !4 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<audioCount>i__Field'
		IL_0091: box !'<audioCount>j__TPar'
		IL_0096: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(object)
		IL_009b: pop
		IL_009c: ldloc.0
		IL_009d: ldstr " }"
		IL_00a2: callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string)
		IL_00a7: pop
		IL_00a8: ldloc.0
		IL_00a9: callvirt instance string [mscorlib]System.Object::ToString()
		IL_00ae: ret
	} // end of method '<>f__AnonymousType1`5'::ToString

	.method public hidebysig virtual 
		instance bool Equals (
			object 'value'
		) cil managed 
	{
		.custom instance void [mscorlib]System.Diagnostics.DebuggerHiddenAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x2ffc
		// Header size: 12
		// Code size: 131 (0x83)
		.maxstack 3
		.locals init (
			[0] class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>
		)

		IL_0000: ldarg.1
		IL_0001: isinst class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>
		IL_0006: stloc.0
		IL_0007: ldloc.0
		IL_0008: brfalse.s IL_0081

		IL_000a: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ok>j__TPar'>::get_Default()
		IL_000f: ldarg.0
		IL_0010: ldfld !0 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<ok>i__Field'
		IL_0015: ldloc.0
		IL_0016: ldfld !0 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<ok>i__Field'
		IL_001b: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ok>j__TPar'>::Equals(!0, !0)
		IL_0020: brfalse.s IL_0081

		IL_0022: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<sid>j__TPar'>::get_Default()
		IL_0027: ldarg.0
		IL_0028: ldfld !1 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<sid>i__Field'
		IL_002d: ldloc.0
		IL_002e: ldfld !1 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<sid>i__Field'
		IL_0033: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<sid>j__TPar'>::Equals(!0, !0)
		IL_0038: brfalse.s IL_0081

		IL_003a: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<playUrl>j__TPar'>::get_Default()
		IL_003f: ldarg.0
		IL_0040: ldfld !2 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<playUrl>i__Field'
		IL_0045: ldloc.0
		IL_0046: ldfld !2 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<playUrl>i__Field'
		IL_004b: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<playUrl>j__TPar'>::Equals(!0, !0)
		IL_0050: brfalse.s IL_0081

		IL_0052: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<encoder>j__TPar'>::get_Default()
		IL_0057: ldarg.0
		IL_0058: ldfld !3 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<encoder>i__Field'
		IL_005d: ldloc.0
		IL_005e: ldfld !3 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<encoder>i__Field'
		IL_0063: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<encoder>j__TPar'>::Equals(!0, !0)
		IL_0068: brfalse.s IL_0081

		IL_006a: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<audioCount>j__TPar'>::get_Default()
		IL_006f: ldarg.0
		IL_0070: ldfld !4 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<audioCount>i__Field'
		IL_0075: ldloc.0
		IL_0076: ldfld !4 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<audioCount>i__Field'
		IL_007b: callvirt instance bool class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<audioCount>j__TPar'>::Equals(!0, !0)
		IL_0080: ret

		IL_0081: ldc.i4.0
		IL_0082: ret
	} // end of method '<>f__AnonymousType1`5'::Equals

	.method public hidebysig virtual 
		instance int32 GetHashCode () cil managed 
	{
		.custom instance void [mscorlib]System.Diagnostics.DebuggerHiddenAttribute::.ctor() = (
			01 00 00 00
		)
		// Method begins at RVA 0x308c
		// Header size: 12
		// Code size: 133 (0x85)
		.maxstack 3
		.locals init (
			[0] int32
		)

		IL_0000: ldc.i4 -1323646120
		IL_0005: stloc.0
		IL_0006: ldc.i4 -1521134295
		IL_000b: ldloc.0
		IL_000c: mul
		IL_000d: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ok>j__TPar'>::get_Default()
		IL_0012: ldarg.0
		IL_0013: ldfld !0 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<ok>i__Field'
		IL_0018: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<ok>j__TPar'>::GetHashCode(!0)
		IL_001d: add
		IL_001e: stloc.0
		IL_001f: ldc.i4 -1521134295
		IL_0024: ldloc.0
		IL_0025: mul
		IL_0026: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<sid>j__TPar'>::get_Default()
		IL_002b: ldarg.0
		IL_002c: ldfld !1 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<sid>i__Field'
		IL_0031: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<sid>j__TPar'>::GetHashCode(!0)
		IL_0036: add
		IL_0037: stloc.0
		IL_0038: ldc.i4 -1521134295
		IL_003d: ldloc.0
		IL_003e: mul
		IL_003f: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<playUrl>j__TPar'>::get_Default()
		IL_0044: ldarg.0
		IL_0045: ldfld !2 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<playUrl>i__Field'
		IL_004a: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<playUrl>j__TPar'>::GetHashCode(!0)
		IL_004f: add
		IL_0050: stloc.0
		IL_0051: ldc.i4 -1521134295
		IL_0056: ldloc.0
		IL_0057: mul
		IL_0058: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<encoder>j__TPar'>::get_Default()
		IL_005d: ldarg.0
		IL_005e: ldfld !3 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<encoder>i__Field'
		IL_0063: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<encoder>j__TPar'>::GetHashCode(!0)
		IL_0068: add
		IL_0069: stloc.0
		IL_006a: ldc.i4 -1521134295
		IL_006f: ldloc.0
		IL_0070: mul
		IL_0071: call class [mscorlib]System.Collections.Generic.EqualityComparer`1<!0> class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<audioCount>j__TPar'>::get_Default()
		IL_0076: ldarg.0
		IL_0077: ldfld !4 class '<>f__AnonymousType1`5'<!'<ok>j__TPar', !'<sid>j__TPar', !'<playUrl>j__TPar', !'<encoder>j__TPar', !'<audioCount>j__TPar'>::'<audioCount>i__Field'
		IL_007c: callvirt instance int32 class [mscorlib]System.Collections.Generic.EqualityComparer`1<!'<audioCount>j__TPar'>::GetHashCode(!0)
		IL_0081: add
		IL_0082: stloc.0
		IL_0083: ldloc.0
		IL_0084: ret
	} // end of method '<>f__AnonymousType1`5'::GetHashCode

	// Properties
	.property instance !'<ok>j__TPar' ok()
	{
		.get instance !0 '<>f__AnonymousType1`5'::get_ok()
	}
	.property instance !'<sid>j__TPar' sid()
	{
		.get instance !1 '<>f__AnonymousType1`5'::get_sid()
	}
	.property instance !'<playUrl>j__TPar' playUrl()
	{
		.get instance !2 '<>f__AnonymousType1`5'::get_playUrl()
	}
	.property instance !'<encoder>j__TPar' encoder()
	{
		.get instance !3 '<>f__AnonymousType1`5'::get_encoder()
	}
	.property instance !'<audioCount>j__TPar' audioCount()
	{
		.get instance !4 '<>f__AnonymousType1`5'::get_audioCount()
	}

} // end of class <>f__AnonymousType1`5

