package funkin.menus;

import funkin.backend.scripting.ModState;

/**
 * 原版主菜单已移除（该模组使用的是 HQMainMenu）。
 * 这个类现在只做一件事：立刻把流程交给 HQMainMenu。
 */
class MainMenuState extends MusicBeatState
{
	public var canAccessDebugMenus:Bool = false;

	public function new() {
		super();
	}

	override function create() {
		super.create();
		FlxG.switchState(new ModState("HQMainMenu"));
	}
}
