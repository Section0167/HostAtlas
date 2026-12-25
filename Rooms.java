package local.atlas;
import java.io.*;
import java.nio.file.*;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;

final class Rooms {
 static void prepare(Path folder,String name)throws IOException {
  Path dir=folder.toAbsolutePath().normalize();
  if(!dir.toRealPath().equals(dir)||name.isBlank()||name.matches(".*[/:\\\\].*")||name.contains("..")||name.chars().anyMatch(c->c<32))throw new IOException("Invalid room");
  Path file=dir.resolve(name+"_spawnregions.lua");
  for(Path p:new Path[]{file,dir.resolve(name+".ini")})
   if(!p.getParent().equals(dir)||!Files.isRegularFile(p)||!p.toRealPath().equals(p)||Files.size(p)>2097152)throw new IOException("Invalid settings");
  String before=Files.readString(file);
  String block;
  try(var in=Rooms.class.getResourceAsStream("server.inc")){
   block=new String(in.readAllBytes(),StandardCharsets.UTF_8);
  }
  if(before.replace("\r\n","\n").stripTrailing().endsWith(block.strip()))return;
  if(before.contains("-- BEGIN HostAtlas")||!before.contains("SpawnRegions"))throw new IOException("Unexpected spawn file");
  byte[] old=before.getBytes(StandardCharsets.UTF_8);
  Path backup=dir.resolve("HostAtlas-backups");
  if(!Files.exists(backup))Files.createDirectory(backup);
  if(!backup.toRealPath().equals(backup))throw new IOException("Invalid backup");
  Path copy=Files.createTempFile(backup,name+"-",".bak");
  Files.write(copy,old);
  Path temp=Files.createTempFile(dir,"atlas",".tmp");
  try{
   Files.writeString(temp,before+block);
   if(!Arrays.equals(old,Files.readAllBytes(copy))||!Arrays.equals(old,Files.readAllBytes(file)))throw new IOException("Settings changed");
   Files.move(temp,file,StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
  }finally{Files.deleteIfExists(temp);}
 }
}
