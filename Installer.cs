using System;
using System.IO;
using System.Net;
using System.Text;
using System.Web.Script.Serialization;
using System.Diagnostics;
using System.Linq;
using System.Security.Cryptography;
using System.Collections.Generic;

class Installer {
 const string page="https://github.com/Section0167/HostAtlas/releases/latest";
 const string api="https://api.github.com/repos/Section0167/HostAtlas/releases/latest";
 static readonly JavaScriptSerializer parser = new JavaScriptSerializer();
 static void Update(){
  Console.WriteLine("Host Atlas 2.1.0");
  try{
   string tag;
   var gh=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles),"GitHub CLI","gh.exe");
   if(File.Exists(gh)){
    var info=new ProcessStartInfo(gh,"api "+api+" --jq .tag_name"){UseShellExecute=false,RedirectStandardOutput=true,CreateNoWindow=true};
    using(var p=Process.Start(info)){
     if(!p.WaitForExit(15000))throw new IOException();
     tag=p.StandardOutput.ReadToEnd().Trim();
    }
   }else{
    var req=(HttpWebRequest)WebRequest.Create(api);
    req.UserAgent="HostAtlas"; req.Timeout=10000;
    using(var sr=new StreamReader(req.GetResponse().GetResponseStream()))
     tag=parser.Deserialize<Dictionary<string,object>>(sr.ReadToEnd())["tag_name"].ToString();
   }
   if(new Version(tag.TrimStart('v'))<=new Version(2,1,0)){Console.WriteLine("Dang dung ban moi nhat.");return;}
   Console.WriteLine("Ban moi "+tag);
  }catch(Exception){Console.WriteLine("Kho rieng tu. Dang nhap GitHub de so sanh phien ban.");}
  Console.WriteLine(page);
  Process.Start(page);
 }
 static void Require(bool ok){
  if(!ok)throw new IOException("Thoat game, kiem tra thu muc HostAtlas va ProjectZomboid64.json. Can ban 42.20.3 chua sua launcher.");
 }
 static void Main(string[] args){
  try{
   Require(args.Length==1);
   if(args[0]=="update"){Update();return;}
   bool add=args[0]=="install";
   Require(add||args[0]=="remove");
   var here=new DirectoryInfo(AppDomain.CurrentDomain.BaseDirectory);
   Require(here.Name=="HostAtlas" && here.Parent!=null);
   for(var p=here;p!=null;p=p.Parent)Require((p.Attributes&FileAttributes.ReparsePoint)==0);
   var dir=here.Parent.FullName;
   var file=Path.Combine(dir,"ProjectZomboid64.json");
   Require(File.Exists(Path.Combine(dir,"ProjectZomboid64.exe"))&&File.Exists(Path.Combine(dir,"projectzomboid.jar")));
   Require(Process.GetProcessesByName("ProjectZomboid64").Length==0);
   Require(new FileInfo(file).Length<1048576&&(File.GetAttributes(file)&FileAttributes.ReparsePoint)==0);
   if(add){
    using(var hash=SHA256.Create())
    using(var stream=File.OpenRead(Path.Combine(here.FullName,"HostAtlas.jar")))
     Require(BitConverter.ToString(hash.ComputeHash(stream)).Replace("-","")=="JARHASH");
   }
   byte[] bytes=File.ReadAllBytes(file);
   var utf=new UTF8Encoding(false,true);
   string old=utf.GetString(bytes);
   var json=parser.Deserialize<Dictionary<string,object>>(old.TrimStart('\uFEFF'));
   const string main="zombie/gameStates/MainScreenState", atlas="local/atlas/AtlasLauncher";
   const string jar="\"projectzomboid.jar\"", both=jar+", \"HostAtlas/HostAtlas.jar\"";
   bool installed=json["mainClass"].ToString()==atlas && old.Contains(both);
   if(installed&&add){Console.WriteLine("Host Atlas 2.1.0 OK");return;}
   if(add)Require(json["mainClass"].ToString()==main && !old.Contains("HostAtlas") && old.Contains(jar) && old.IndexOf(jar)==old.LastIndexOf(jar));
   else Require(installed);
   var next=add?old.Replace(main,atlas).Replace(jar,both):old.Replace(atlas,main).Replace(both,jar);
   var check=parser.Deserialize<Dictionary<string,object>>(next.TrimStart('\uFEFF'));
   Require(check["mainClass"].ToString()==(add?atlas:main));
   Require(((System.Collections.IEnumerable)check["classpath"]).Cast<object>().Count(v=>v.ToString()=="HostAtlas/HostAtlas.jar")== (add?1:0));
   var backup=Path.Combine(dir,"Atlas-config-"+Guid.NewGuid().ToString("N")+".bak");
   var temp=backup+".tmp";
   using(var stream=new FileStream(temp,FileMode.CreateNew,FileAccess.Write)){
    var data=utf.GetBytes(next);
    stream.Write(data,0,data.Length);
   }
   Require(File.ReadAllBytes(file).SequenceEqual(bytes));
   File.Replace(temp,file,backup);
   Require(File.ReadAllBytes(backup).SequenceEqual(bytes));
   Console.WriteLine("Backup: "+Path.GetFileName(backup));
   Console.WriteLine(add?"Host Atlas 2.1.0 OK. Mo ProjectZomboid64.exe > Host > Start > F6.":"Da go launcher. Xem README de phuc hoi cau hinh phong.");
  }catch(Exception e){Console.WriteLine(e.Message);Environment.ExitCode=1;}
 }
}

