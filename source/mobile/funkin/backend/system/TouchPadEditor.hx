package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.input.touch.FlxTouch;
import funkin.backend.MusicBeatSubstate;
import funkin.backend.MusicBeatState;

/**
 * 触屏按键位置编辑器。
 *
 * 设置 → 移动端 界面里按手机上的 C 键（或键盘 C）就能进来：
 * 手指按住任意方向键 / 动作键拖动即可，松手后位置记在本地，
 * 之后所有界面新建的方向键都会用这套位置。
 */
class TouchPadEditor extends MusicBeatSubstate
{
	static var LAYOUTS:Array<String> = ['LEFT_FULL', 'RIGHT_FULL', 'LEFT_CROSS', 'RIGHT_CROSS'];
	static var LAYOUT_NAMES:Array<String> = ['左方向键', '右方向键', '左十字键', '右十字键'];

	var pad:TouchPad;
	var dragging:TouchButton = null;
	var layoutIndex:Int = 0;
	var actionMode:String = 'A_B';

	var bg:FlxSprite;
	var title:FlxText;
	var hint:FlxText;
	var layoutBtn:FlxText;
	var saveBtn:FlxText;
	var resetBtn:FlxText;

	var prevPadVisible:Bool = true;
	var baseDPad:String = 'LEFT_FULL';
	var baseAction:String = 'A_B';

	public function new(?dpadMode:String = 'LEFT_FULL', ?action:String = 'A_B')
	{
		super();

		actionMode = action;
		baseAction = action;
		baseDPad = (dpadMode.indexOf('RIGHT') >= 0 ? 'RIGHT_FULL' : 'LEFT_FULL');
		layoutIndex = 0;
		for (i in 0...LAYOUTS.length)
			if (LAYOUTS[i] == dpadMode)
				layoutIndex = i;

		prevPadVisible = (MusicBeatState.getState().touchPad != null ? MusicBeatState.getState().touchPad.visible : true);
		if (MusicBeatState.getState().touchPad != null)
			MusicBeatState.getState().touchPad.visible = false;

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
		bg.alpha = 0.65;
		add(bg);

		title = makeText(40, 30, '触屏按键位置：拖动摆好后点保存');
		add(title);

		layoutBtn = makeButton(40, 110, '布局：${LAYOUT_NAMES[layoutIndex]}（点这里换）');
		saveBtn = makeButton(40, 180, '保存并退出');
		resetBtn = makeButton(40, 250, '恢复默认位置');

		hint = makeText(40, FlxG.height - 70, '提示：按住按键拖动即可，手机上不用键盘也能操作。');
		hint.color = 0xFFAAAAAA;
		add(hint);

		buildPad();
	}

	function makeText(x:Float, y:Float, text:String):FlxText
	{
		var t = new FlxText(x, y, FlxG.width - x - 40, text);
		t.setFormat(Paths.font('shingo.otf'), 26, FlxColor.WHITE, 'left');
		return t;
	}

	function makeButton(x:Float, y:Float, text:String):FlxText
	{
		var t = makeText(x, y, text);
		t.color = 0xFF7CFC00;
		add(t);
		return t;
	}

	function buildPad():Void
	{
		if (pad != null)
		{
			remove(pad);
			pad = FlxDestroyUtil.destroy(pad);
		}

		pad = new TouchPad(LAYOUTS[layoutIndex], actionMode);
		MobileData.applyPadPositions(pad);
		pad.alpha = 1;
		add(pad);

		if (layoutBtn != null)
			layoutBtn.text = '布局：${LAYOUT_NAMES[layoutIndex]}（点这里换）';
	}

	override function update(elapsed:Float)
	{
		// 键盘兜底（电脑上调试用）
		if (FlxG.keys.justPressed.TAB)
			cycleLayout();
		if (FlxG.keys.justPressed.R)
			resetPositions();
		if (FlxG.keys.justPressed.ESCAPE)
			saveAndClose();

		var touch:FlxTouch = FlxG.touches.getFirst();
		var touchX:Float = (touch != null ? touch.screenX : FlxG.mouse.screenX);
		var touchY:Float = (touch != null ? touch.screenY : FlxG.mouse.screenY);
		var holding:Bool = (touch != null ? touch.pressed : FlxG.mouse.pressed);
		var justPressed:Bool = (touch != null ? touch.justPressed : FlxG.mouse.justPressed);

		if (justPressed)
		{
			if (inside(layoutBtn, touchX, touchY))
			{
				cycleLayout();
				super.update(elapsed);
				return;
			}
			if (inside(saveBtn, touchX, touchY))
			{
				saveAndClose();
				super.update(elapsed);
				return;
			}
			if (inside(resetBtn, touchX, touchY))
			{
				resetPositions();
				super.update(elapsed);
				return;
			}
		}

		if (dragging == null)
		{
			if (holding)
			{
				pad.forEachAlive(function(button:TouchButton)
				{
					if (dragging != null || button == null || !button.visible)
						return;
					if (touchX >= button.x && touchX <= button.x + button.width && touchY >= button.y && touchY <= button.y + button.height)
						dragging = button;
				});
			}
		}
		else
		{
			dragging.x = Std.int(touchX - dragging.width / 2);
			dragging.y = Std.int(touchY - dragging.height / 2);
			if (!holding)
				dragging = null;
		}

		super.update(elapsed);
	}

	function inside(element:FlxText, x:Float, y:Float):Bool
	{
		return element != null && element.visible && x >= element.x && x <= element.x + element.width && y >= element.y
			&& y <= element.y + element.height;
	}

	function cycleLayout():Void
	{
		layoutIndex = (layoutIndex + 1) % LAYOUTS.length;
		buildPad();
		FlxG.sound.play(Paths.sound('menu/scroll'));
	}

	function resetPositions():Void
	{
		MobileData.resetPadPositions(pad);
		buildPad();
		FlxG.sound.play(Paths.sound('menu/cancel'));
	}

	function saveAndClose():Void
	{
		MobileData.savePadPositions(pad);
		Options.padStyle = (LAYOUTS[layoutIndex].indexOf('CROSS') >= 0 ? 'CROSS' : 'ARROWS');
		Options.save();
		FlxG.sound.play(Paths.sound('menu/confirm'));

		// 删掉旧触屏后必须按新样式重建，否则退出设置界面时按键全没了
		var st = MusicBeatState.getState();
		if (st.touchPad != null)
			st.removeTouchPad();
		st.addTouchPad(baseDPad, baseAction);
		st.addTouchPadCamera();

		prevPadVisible = true;
		close();
	}

	override function close():Void
	{
		if (pad != null)
		{
			remove(pad);
			pad = FlxDestroyUtil.destroy(pad);
			pad = null;
		}
		if (MusicBeatState.getState().touchPad != null)
			MusicBeatState.getState().touchPad.visible = prevPadVisible;
		super.close();
	}
}
#end
