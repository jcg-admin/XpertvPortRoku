using System;
using System.Threading;
class Probe {
 static void Main() {
 foreach (var name in new string[] {null,"XPR-Mutex-Probe-0030","NuGet-Migrations"}) {
 try {using(var m = new Mutex(false,name)){bool held=m.WaitOne(1000); Console.WriteLine((name??"unnamed")+": acquired="+held); if(held)m.ReleaseMutex();}}
 catch(Exception e){Console.WriteLine((name??"unnamed")+": "+e.ToString());}
 }
 }
}
