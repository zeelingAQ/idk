package funkin.menus;

import funkin.backend.scripting.ModState;

/**
 * 原版故事模式周目选择界面已移除（该模组使用的是 HQMainMenu 的剧情流程）。
 * 这个类现在只做一件事：立刻把流程交给 HQMainMenu。
 */
class StoryMenuState extends MusicBeatState
{
	public function new() {
		super();
	}

	override function create() {
		super.create();
		FlxG.switchState(new ModState("HQMainMenu"));
	}
}
