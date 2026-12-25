#!/bin/sh
# SETUP FOR MAC AND LINUX SYSTEMS!!!
# REMINDER THAT YOU NEED HAXE INSTALLED PRIOR TO USING THIS
# https://haxe.org/download
echo Installing dependencies...
#Universal
haxelib git flixel https://github.com/FunkinCrew/flixel.git 85273538e0c9e9273d7830c232d62e78be8d7439 --quiet --skip-dependencies
haxelib git grig.audio https://gitlab.com/haxe-grig/grig.audio.git cbf91e2180fd2e374924fe74844086aab7891666 
haxelib git flxanimate https://github.com/Psych-Slice/FlxAnimate.git 82a720663f9ed6328d91a727c2b17501d91e3b11 --skip-dependencies
haxelib git flixel-animate https://github.com/FunkinCrew/flixel-animate.git f3f211c82187c17d19492cc4ad1c287cbd05840e --skip-dependencies
haxelib git funkin.vis https://github.com/FunkinCrew/funkVis b6717304eb154f7b1201ca56b789c01b6a43439f --skip-dependencies
haxelib git hxcpp https://github.com/FunkinCrew/hxcpp.git 16b6ad69cde1eb9d16eac29a319bc0ccb4dce925 --quiet --skip-dependencies

haxelib git openfl https://github.com/FunkinCrew/openfl.git a9c473b10bc18af9d0101d9837aa96b8bfacc047 --quiet --skip-dependencies
haxelib dev lime "$(pwd)/lime"

haxelib git flixel-addons https://github.com/FunkinCrew/flixel-addons.git 922bcc04bb8eac7dd69fc208877d94c8dc239dd2 --quiet --skip-dependencies
haxelib install flixel-tools 1.5.1 --quiet --skip-dependencies
haxelib install hscript-iris 1.1.3 --quiet --skip-dependencies
haxelib install tjson 1.4.0 --quiet --skip-dependencies

#Specific
haxelib install hxdiscord_rpc 1.2.4 --quiet --skip-dependencies
haxelib git hxCodec https://github.com/polybiusproxy/hxCodec.git 0a51aed0d9523d22a83e453ce7b593ec7fed4742 --skip-dependencies
haxelib git linc_luajit https://github.com/superpowers04/linc_luajit 1906c4a96f6bb6df66562b3f24c62f4c5bba14a7 --skip-dependencies
(cd "$(haxelib libpath hxcpp)/tools/hxcpp" && haxe compile.hxml) || exit 1
python3 setup/patch-flxanimate.py "$(haxelib libpath flxanimate)" || exit 1
python3 setup/patch-openfl.py "$(haxelib libpath openfl)" || exit 1
python3 setup/patch-flixel.py "$(haxelib libpath flixel)" || exit 1
python3 setup/patch-hxvlc.py "$(haxelib libpath hxvlc)" || exit 1
echo Finished!
