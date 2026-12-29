cd ~/apex
c=$(timeout 40 godot --headless --path . --quit-after 5 2>&1 | grep -E 'ERROR|at:' | head -${2:-16})
[ -n "$c" ] && { echo "$c"; exit 1; }
for k in $1; do
 if [ $k = shots ]; then (timeout 60 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --audio-driver Dummy -- --shots >out/$k.log 2>&1)&
 else (timeout 60 godot --headless --path . -- --$k >out/$k.log 2>&1)& fi; done; wait
for k in $1; do echo "== $k"; grep -vE '^$|Godot Engine|OpenGL|V-Sync|gl_manager|APEX ready|godot-cpu' out/$k.log | cut -c1-400 | head -14; done
