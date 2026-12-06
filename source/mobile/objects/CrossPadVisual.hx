package mobile.objects;

import flixel.group.FlxSpriteGroup;

/**
 * 打歌时十字键的外观。
 * 和 Hitbox 一样是源码里的常驻对象：创建时机、显隐时机、透明度都由外层跟着 Hitbox 走，
 * 不靠倒计时回调，也不做任何按下动画。
 */
class CrossPadVisual extends FlxSpriteGroup
{
	var keys:Map<String, Array<FlxSprite>> = [];

	public function new(?cam:FlxCamera, ?hb:Hitbox)
	{
		super(0, 0);
		scrollFactor.set();
		build();
		alpha = Options.touchPadAlpha;
		visible = false;
		if (cam != null)
			cameras = [cam];
		if (hb != null)
			bind(hb);
	}

	/** 按下/松开只切图集自带的按下帧，不缩放、不改透明度 */
	function bind(hb:Hitbox):Void
	{
		hb.onButtonDown.add(b -> setPressed(dirOf(hb, b), true));
		hb.onButtonUp.add(b -> setPressed(dirOf(hb, b), false));
	}

	function dirOf(hb:Hitbox, b:TouchButton):String
	{
		if (b == null) return null;
		if (b == hb.buttonUp) return 'UP';
		if (b == hb.buttonDown) return 'DOWN';
		if (b == hb.buttonLeft) return 'LEFT';
		if (b == hb.buttonRight) return 'RIGHT';
		if (b == hb.buttonExtra) return 'EXTRA_1';
		return null;
	}

	function setPressed(dir:String, pressed:Bool):Void
	{
		if (dir == null) return;
		var arr = keys.get(dir);
		if (arr == null) return;
		for (spr in arr)
		{
			if (spr.animation != null && spr.numFrames > 1)
				spr.animation.frameIndex = pressed ? 1 : 0;
		}
	}

	function build():Void
	{
		final S:Int = MobileData.CROSS_SIZE;

		var p = MobileData.crossKeyCenter('UP');
		makeKey('UP', 0xFF12FA05, p[0], p[1], S);
		p = MobileData.crossKeyCenter('DOWN');
		makeKey('DOWN', 0xFF00FFFF, p[0], p[1], S);
		p = MobileData.crossKeyCenter('LEFT');
		makeKey('LEFT', 0xFFC24B99, p[0], p[1], S);
		p = MobileData.crossKeyCenter('RIGHT');
		makeKey('RIGHT', 0xFFF9393F, p[0], p[1], S);

		if (funkin.game.PlayState.qqqeb)
		{
			p = MobileData.crossKeyCenter('EXTRA_1');
			makeKey('EXTRA_1', 0xFF0066FF, p[0], p[1], Std.int(S * 0.9));
		}
	}

	/** 摆位改动后重建（编辑器保存时可选调用） */
	public function rebuild():Void
	{
		while (length > 0)
			remove(members[0], true);
		build();
	}

	function addKeySprite(dir:String, spr:FlxSprite):Void
	{
		var arr = keys.get(dir);
		if (arr == null)
		{
			arr = [];
			keys.set(dir, arr);
		}
		arr.push(spr);
	}

	function makeKey(dir:String, color:Int, cx:Float, cy:Float, size:Int):Void
	{
		// 旧版图集：和设置界面里的触屏按钮同一张图，1.5 倍常态大小
		if (Options.oldPadTexture)
		{
			final nm:String = (dir == 'EXTRA_1' ? 'd' : dir.toLowerCase());
			final path:String = 'assets/mobile/images/virtualpad/$nm.png';
			if (openfl.utils.Assets.exists(path))
			{
				final bmd = openfl.utils.Assets.getBitmapData(path);
				final fw:Int = Std.int(bmd.width / 2);
				final dw:Int = Std.int(fw * 1.5);
				final dh:Int = Std.int(bmd.height * 1.5);
				var pad = new FlxSprite(cx - dw / 2, cy - dh / 2);
				pad.loadGraphic(bmd, true, fw, bmd.height);
				pad.animation.frameIndex = 0;
				pad.setGraphicSize(dw, dh);
				pad.updateHitbox();
				pad.color = color;
				pad.antialiasing = Options.antialiasing;
				pad.scrollFactor.set();
				add(pad);
				addKeySprite(dir, pad);
				return;
			}
		}

		final bgPath = 'assets/mobile/images/touchpad/bg.png';
		final arrowPath = 'assets/mobile/images/touchpad/$dir.png';

		if (openfl.utils.Assets.exists(bgPath))
		{
			var ring = new FlxSprite(cx - size * 0.62, cy - size * 0.62);
			ring.loadGraphic(openfl.utils.Assets.getBitmapData(bgPath));
			ring.setGraphicSize(Std.int(size * 1.24), Std.int(size * 1.24));
			ring.updateHitbox();
			ring.color = color;
			ring.antialiasing = Options.antialiasing;
			ring.scrollFactor.set();
			add(ring);
			addKeySprite(dir, ring);
		}

		if (!openfl.utils.Assets.exists(arrowPath))
			return;

		var arrow = new FlxSprite(cx - size / 2, cy - size / 2);
		arrow.loadGraphic(openfl.utils.Assets.getBitmapData(arrowPath));
		arrow.setGraphicSize(size, size);
		arrow.updateHitbox();
		arrow.color = color;
		arrow.antialiasing = Options.antialiasing;
		arrow.scrollFactor.set();
		add(arrow);
		addKeySprite(dir, arrow);
	}
}
