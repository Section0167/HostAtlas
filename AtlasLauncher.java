package local.atlas;

import java.io.InputStream;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import zombie.GameWindow;
import zombie.Lua.LuaManager;
import zombie.gameStates.MainScreenState;

import zombie.ui.UIElement;
import zombie.ui.UIManager;

public final class AtlasLauncher {
    public static void main(String[] args) throws Exception {
        System.out.println("[Atlas] Host Atlas 2.1.0");
        Thread observer = new Thread(AtlasLauncher::watch, "Atlas UI lifecycle");
        observer.setDaemon(true);
        observer.start();
        MainScreenState.main(args);
    }

    private static void watch() {
        try {
            Thread.sleep(5000);
            var registered = new java.lang.ref.WeakReference<Object>(null);
            while (!Thread.currentThread().isInterrupted()) {
                Thread.sleep(500);
                if (!GameWindow.isIngameState()) {
                    if (LuaManager.env!=null && LuaManager.env!=menu.get()) UIManager.AddUI(new Menu(LuaManager.env));
                    continue;
                }
                Object env = LuaManager.env;
                if (env != null && env != registered.get() && LuaManager.GlobalObject.isCoopHost()) {
                    registered = new java.lang.ref.WeakReference<>(env);
                    UIManager.AddUI(new Loader(env));
                    System.out.println("[Atlas] queued host UI");
                }
            }
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        } catch (Throwable e) {
            e.printStackTrace();
        }
    }

    private static final class Loader extends UIElement {
        private final Object owner;
        private boolean done;
        Loader(Object owner) { this.owner = owner; }
        @Override public void update() {
            if (done) return;
            done = true;
            UIManager.RemoveElement(this);
            if (owner != LuaManager.env || !LuaManager.GlobalObject.isCoopHost()) return;
            try (InputStream input = AtlasLauncher.class.getResourceAsStream("HostAtlas.lua")) {
                var closure = LuaCompiler.loadis(input, "HostAtlas.lua", LuaManager.env);
                Object[] result = LuaManager.caller.pcall(LuaManager.thread, closure, new Object[0]);
                if (!Boolean.TRUE.equals(result[0])) System.err.println("[Atlas] UI error " + result[1]);
            } catch (Exception e) {
                e.printStackTrace();
            }
        }
    }

    static volatile java.lang.ref.WeakReference<Object> menu=new java.lang.ref.WeakReference<>(null);
    private static final class Menu extends UIElement {
        final Object owner;
        Menu(Object env){owner=env;}
        @Override public void update(){
            UIManager.RemoveElement(this);
            if(owner!=LuaManager.env || owner==menu.get() || GameWindow.isIngameState() || LuaManager.env.rawget("CoopOptionsScreen")==null)return;
            se.krka.kahlua.vm.JavaFunction prepare=(frame,count)->{
                try{
                    Rooms.prepare(java.nio.file.Path.of(zombie.ZomboidFileSystem.instance.getCacheDir(),"Server"),(String)frame.get(0));
                    System.out.println("[Atlas] room ready");
                    return frame.push(Boolean.TRUE);
                }catch(Exception e){
                    System.err.println("[Atlas] "+e);
                    return frame.push(Boolean.FALSE);
                }
            };
            try(var in=AtlasLauncher.class.getResourceAsStream("Menu.lua")){
                var closure=LuaCompiler.loadis(in,"Menu.lua",LuaManager.env);
                Object[] r=LuaManager.caller.pcall(LuaManager.thread,closure,new Object[]{prepare});
                if(Boolean.TRUE.equals(r[0]) && r.length>1 && Boolean.TRUE.equals(r[1]))menu=new java.lang.ref.WeakReference<>(owner);
                else if(!Boolean.TRUE.equals(r[0])) System.err.println("[Atlas] menu error "+r[1]);
            }catch(Exception e){e.printStackTrace();}
        }
    }
}
