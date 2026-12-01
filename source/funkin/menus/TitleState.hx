package funkin.menus;

import funkin.backend.scripting.ModState;

/**
 * 原版标题界面已移除（该模组使用的是 HQTitle / HQSetup）。
 * 这个类现在只做一件事：立刻把流程交给模组的 HQ 界面。
 */
class TitleState extends MusicBeatState
{
	public static var initialized:Bool = false;

	public function new() {
		super();
	}

	override function create() {
		super.create();
		FlxG.switchState(new ModState("HQSetup"));
	}
}
