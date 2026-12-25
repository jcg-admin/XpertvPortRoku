from pathlib import Path
src=Path('Installer.original').read_text()
product=src[src.index('    internal enum RetirementOutcome'):src.index('    public class MainForm : Form')]
Path('Direct.cs').write_text('using System; using System.IO; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;\n'+product)
