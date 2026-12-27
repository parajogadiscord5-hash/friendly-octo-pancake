package states;

import flixel.addons.display.FlxBackdrop;
import flixel.math.FlxRect;
import flixel.effects.FlxFlicker;
import openfl.display.BlendMode;
import options.OptionsState;
import backend.Song;
import states.editors.MasterEditorMenu;

class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '0.7.3';
	public static var curSelected:Int = 0;

	// ordem no disco (de cima para baixo)
	var items:Array<String> = ['start', 'computer', 'gallery', 'credits', 'options'];

	// ajustes de posição
	static inline var DISC_X:Float = 1290;
	static inline var DISC_Y:Float = 360;
	static inline var RADIUS:Float = 290;
	static inline var STEP:Float = 35; // graus entre os botões
	static inline var VIEW_X:Float = 28;
	static inline var VIEW_W:Float = 622;

	var disc:FlxSprite;
	var arrow:FlxSprite;
	var staticFx:FlxSprite;
	var buttons:Array<FlxSprite> = [];
	var previews:Map<String, FlxSprite> = new Map();

	// EDITE OS CRÉDITOS AQUI
	static inline var CREDITOS:String = 'CRÉDITOS\n\nSeu nome - Criador\nNome 2 - Arte\nNome 3 - Música';
	var creditsGroup:FlxTypedGroup<FlxSprite>;
	var target:Int = 0;
	var shown:Float = 0;
	var confirmed:Bool = false;
	var touchStartY:Float = 0;
	var swiped:Bool = false;

	override function create()
	{
		#if MODS_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();

		persistentUpdate = persistentDraw = true;
		target = curSelected;
		shown = target;

		FlxG.sound.playMusic(Paths.music('menu'));

		var bg = image('background', 0, 0);
		bg.setGraphicSize(FlxG.width);
		bg.updateHitbox();
		bg.screenCenter();
		add(bg);

		add(new FlxSprite(VIEW_X, 0).makeGraphic(Std.int(VIEW_W), FlxG.height, FlxColor.BLACK));

		for (id in ['start', 'options', 'credits'])
		{
			var p = image('pv_' + id, VIEW_X, 0);
			previews.set(id, p);
			add(p);
		}

		staticFx = new FlxSprite(VIEW_X, 0);
		staticFx.frames = Paths.getSparrowAtlas('irida/previewstatic');
		staticFx.animation.addByPrefix('idle', 'Static instance 1', 24, true);
		staticFx.animation.play('idle');
		staticFx.setGraphicSize(Std.int(VIEW_W), FlxG.height);
		staticFx.updateHitbox();
		staticFx.blend = BlendMode.ADD;
		add(staticFx);

		var glass = image('previewglass', VIEW_X, 0);
		glass.setGraphicSize(Std.int(VIEW_W), FlxG.height);
		glass.updateHitbox();
		glass.blend = BlendMode.MULTIPLY;
		add(glass);

		var frame = image('frame', 0, 0);
		frame.scale.set(0.66, 0.66);
		frame.updateHitbox();
		frame.setPosition(-164, -150);
		add(frame);

		disc = image('disc', 0, 0);
		disc.scale.set(0.61, 0.61);
		disc.updateHitbox();
		disc.setPosition(DISC_X - disc.width / 2, DISC_Y - disc.height / 2);
		add(disc);

		for (name in items)
		{
			var b = new FlxSprite();
			b.frames = Paths.getSparrowAtlas('irida/menubuttons');
			b.animation.addByPrefix('idle', name + '0', 24, true);
			b.animation.addByPrefix('selected', name + '1', 24, true);
			b.animation.play('idle');
			b.antialiasing = ClientPrefs.data.antialiasing;
			buttons.push(b);
			add(b);
		}

		arrow = image('selectorarrow', 0, 0);
		arrow.scale.set(0.46, 0.46);
		arrow.updateHitbox();
		arrow.setPosition(785 - arrow.width / 2, DISC_Y - arrow.height / 2);
		add(arrow);

		addSpikes('spikestop', false, 40);
		addSpikes('spikesbottom', true, -40);

		add(new FlxText(12, FlxG.height - 24, 0, 'Psych Engine v' + psychEngineVersion, 14));

		creditsGroup = new FlxTypedGroup<FlxSprite>();
		var cs = image('credits_screen', -18, 0);
		cs.setGraphicSize(0, FlxG.height);
		cs.updateHitbox();
		creditsGroup.add(cs);
		var ct = new FlxText(390, 170, 560, CREDITOS, 34);
		ct.setFormat(Paths.font('vcr.ttf'), 34, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		creditsGroup.add(ct);
		creditsGroup.visible = false;
		add(creditsGroup);

		change(0, false);
		updateWheel();
		super.create();
	}

	function image(name:String, x:Float, y:Float):FlxSprite
	{
		var s = new FlxSprite(x, y).loadGraphic(Paths.image('irida/' + name));
		s.antialiasing = ClientPrefs.data.antialiasing;
		return s;
	}

	function addSpikes(name:String, bottom:Bool, speed:Float)
	{
		var s = new FlxBackdrop(Paths.image('irida/' + name), X);
		s.scale.set(0.6, 0.6);
		s.updateHitbox();
		s.y = bottom ? FlxG.height - s.height : 0;
		s.velocity.x = speed;
		s.antialiasing = ClientPrefs.data.antialiasing;
		add(s);
	}

	override function update(elapsed:Float)
	{
		var ratio:Float = Math.min(1, elapsed * 10);
		shown = FlxMath.lerp(shown, target, ratio);
		staticFx.alpha = FlxMath.lerp(staticFx.alpha, 0.2, Math.min(1, elapsed * 5));

		if (creditsGroup.visible)
		{
			var close:Bool = controls.BACK || controls.ACCEPT || FlxG.mouse.justReleased;
			#if android
			close = close || FlxG.android.justReleased.BACK;
			#end
			if (close)
			{
				creditsGroup.visible = false;
				confirmed = false;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				FlxG.sound.playMusic(Paths.music('menu'));
			}
		}
		else if (confirmed)
			disc.angle += 900 * elapsed;
		else
		{
			disc.angle = FlxMath.lerp(disc.angle, 0, ratio);

			if (controls.UI_UP_P) change(-1);
			if (controls.UI_DOWN_P) change(1);
			if (FlxG.mouse.wheel != 0) change(FlxG.mouse.wheel > 0 ? -1 : 1);
			if (controls.ACCEPT) confirm();
			handlePointer();

			var back:Bool = controls.BACK;
			#if android
			back = back || FlxG.android.justReleased.BACK;
			#end
			if (back && !confirmed)
			{
				confirmed = true;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new TitleState());
			}

			#if desktop
			if (controls.justPressed('debug_1'))
			{
				confirmed = true;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		updateWheel();
		super.update(elapsed);
	}

	function updateWheel()
	{
		var total:Int = items.length;
		for (i in 0...total)
		{
			var d:Float = (i - shown) % total;
			if (d < -total / 2) d += total;
			if (d >= total / 2) d -= total;

			var rad:Float = d * STEP * Math.PI / 180;
			var b = buttons[i];
			var size:Float = 1 - Math.min(Math.abs(d), 1) * 0.25;
			b.scale.set(size, size);
			b.updateHitbox();
			b.setPosition(DISC_X - Math.cos(rad) * RADIUS - b.width / 2, DISC_Y + Math.sin(rad) * RADIUS - b.height / 2);
			b.angle = -d * STEP;
		}
	}

	function change(dir:Int, sound:Bool = true)
	{
		target += dir;
		curSelected = ((target % items.length) + items.length) % items.length;

		for (i in 0...buttons.length)
		{
			buttons[i].animation.play(i == curSelected ? 'selected' : 'idle');
		}
		// computer e gallery não têm imagem: fica só a estática
		for (id => s in previews)
			s.visible = (id == items[curSelected]);

		disc.angle = -dir * STEP;
		staticFx.alpha = 1;
		if (sound) FlxG.sound.play(Paths.sound('scrollMenu'));
	}

	// toque no celular (ou mouse no PC)
	function handlePointer()
	{
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
			pointer(t.screenX, t.screenY, t.justPressed, t.justReleased);
		#elseif FLX_MOUSE
		pointer(FlxG.mouse.screenX, FlxG.mouse.screenY, FlxG.mouse.justPressed, FlxG.mouse.justReleased);
		#end
	}

	function pointer(x:Float, y:Float, pressed:Bool, released:Bool)
	{
		if (confirmed) return;
		if (pressed)
		{
			touchStartY = y;
			swiped = false;
		}
		if (!released || swiped) return;

		// deslizar para cima/baixo gira o disco
		if (Math.abs(y - touchStartY) > 50)
		{
			swiped = true;
			change(y < touchStartY ? 1 : -1);
			return;
		}

		for (i in 0...buttons.length)
		{
			var mid = buttons[i].getMidpoint();
			if (Math.abs(x - mid.x) < 140 && Math.abs(y - mid.y) < 60)
			{
				if (i == curSelected) confirm();
				else
				{
					var diff:Int = (i - curSelected + items.length) % items.length;
					if (diff > items.length / 2) diff -= items.length;
					change(diff);
				}
				return;
			}
		}

		// tocar na prévia ou na seta também confirma
		if (x < VIEW_X + VIEW_W || (x > arrow.x && x < arrow.x + arrow.width && y > arrow.y && y < arrow.y + arrow.height))
			confirm();
	}

	function confirm()
	{
		var choice:String = items[curSelected];
		if (choice == 'gallery') // ainda sem tela
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			FlxG.camera.shake(0.005, 0.2);
			return;
		}

		confirmed = true;
		FlxG.sound.play(Paths.sound('confirm'));
		FlxFlicker.flicker(buttons[curSelected], 1, 0.06, true);

		new FlxTimer().start(1, function(_)
		{
			switch (choice)
			{
				case 'start':
					Difficulty.resetList();
					PlayState.SONG = Song.loadFromJson('irida', 'irida');
					PlayState.isStoryMode = false;
					PlayState.storyDifficulty = 1;
					LoadingState.loadAndSwitchState(new PlayState());
				case 'computer':
					MusicBeatState.switchState(new FreeplayState());
				case 'credits':
					creditsGroup.visible = true;
					FlxG.sound.playMusic(Paths.music('credits'));
				case 'options':
					OptionsState.onPlayState = false;
					if (PlayState.SONG != null)
					{
						PlayState.SONG.arrowSkin = null;
						PlayState.SONG.splashSkin = null;
						PlayState.stageUI = 'normal';
					}
					MusicBeatState.switchState(new OptionsState());
			}
		});
	}
}.length < 1)
		{
			for (btn in buttons) btn.enabled = false;
			button.focusChangeCallback = null;
		}
		
		add(bgList);
		add(modsGroup);
		_lastControllerMode = controls.controllerMode;

		changeSelectedMod();

		var bottomBG = new FlxSprite(0, FlxG.height - 26).makeGraphic(FlxG.width, 26, 0xFF000000);
		bottomBG.alpha = 0.6;
		add(bottomBG);

		var bottomText = new FlxText(bottomBG.x, bottomBG.y + 4, FlxG.width, Language.getPhrase('mods_leave', "Press {1} To Leave", [daButton]), 16);
		bottomText.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER);
		bottomText.scrollFactor.set();
		add(bottomText);

		addTouchPad('UP_DOWN', 'B');
		touchPad.y -= 215; // so that you can press the buttons.
		if (controls.mobileC)
			touchPad.alpha = 0.3;
		super.create();
	}
	
	var nextAttempt:Float = 1;
	var holdingMod:Bool = false;
	var mouseOffsets:FlxPoint = new FlxPoint();
	var holdingElapsed:Float = 0;
	var gottaClickAgain:Bool = false;

	var holdTime:Float = 0;
	var exiting:Bool = false;
	override function update(elapsed:Float)
	{
		if(controls.BACK && hoveringOnMods && !exiting)
		{
			exiting = true;
			saveTxt();

			FlxG.sound.play(Paths.sound('cancelMenu'));
			if(waitingToRestart)
			{
				//MusicBeatState.switchState(new TitleState());
				TitleState.initialized = false;
				TitleState.closedState = false;
				FlxG.sound.music.fadeOut(0.3);
				if(FreeplayState.vocals != null)
				{
					FreeplayState.vocals.fadeOut(0.3);
					FreeplayState.vocals = null;
				}
				FlxG.camera.fade(FlxColor.BLACK, 0.5, false, FlxG.resetGame, false);
			}
			else MusicBeatState.switchState(new MainMenuState());

			persistentUpdate = false;
			FlxG.autoPause = ClientPrefs.data.autoPause;
			FlxG.mouse.visible = false;
			return;
		}

		if(Math.abs(FlxG.mouse.deltaX) > 10 || Math.abs(FlxG.mouse.deltaY) > 10)
		{
			controls.controllerMode = false;
			if(!FlxG.mouse.visible) FlxG.mouse.visible = true;
		}
		
		if(controls.controllerMode != _lastControllerMode)
		{
			if(controls.controllerMode) FlxG.mouse.visible = false;
			_lastControllerMode = controls.controllerMode;
		}

		if(controls.UI_DOWN_R || controls.UI_UP_R) holdTime = 0;

		if(modsList.all.length > 0)
		{
			if(controls.controllerMode && holdingMod)
			{
				holdingMod = false;
				holdingElapsed = 0;
				updateItemPositions();
			}

			var lastMode = hoveringOnMods;
			if(modsList.all.length > 1)
			{
				if(!controls.mobileC && FlxG.mouse.justPressed)
				{
					for (i in centerMod-2...centerMod+3)
					{
						var mod = modsGroup.members[i];
						if(mod != null && mod.visible && FlxG.mouse.overlaps(mod))
						{
							hoveringOnMods = true;
							var button = getButton();
							button.ignoreCheck = button.onFocus = false;
							mouseOffsets.x = FlxG.mouse.x - mod.x;
							mouseOffsets.y = FlxG.mouse.y - mod.y;
							curSelectedMod = i;
							changeSelectedMod();
							break;
						}
					}
					hoveringOnMods = true;
					var button = getButton();
					button.ignoreCheck = button.onFocus = false;
					gottaClickAgain = false;
				}

				if(hoveringOnMods)
				{
					var shiftMult:Int = (FlxG.keys.pressed.SHIFT || FlxG.gamepads.anyPressed(LEFT_SHOULDER) || FlxG.gamepads.anyPressed(RIGHT_SHOULDER)) ? 4 : 1;
					if(controls.UI_DOWN_P)
						changeSelectedMod(shiftMult);
					else if(controls.UI_UP_P)
						changeSelectedMod(-shiftMult);
					else if(FlxG.mouse.wheel != 0)
						changeSelectedMod(-FlxG.mouse.wheel * shiftMult, true);
					else if(FlxG.keys.justPressed.HOME || FlxG.keys.justPressed.END ||
						FlxG.gamepads.anyJustPressed(LEFT_TRIGGER) || FlxG.gamepads.anyJustPressed(RIGHT_TRIGGER))
					{
						if(FlxG.keys.justPressed.END || FlxG.gamepads.anyJustPressed(RIGHT_TRIGGER)) curSelectedMod = modsList.all.length-1;
						else curSelectedMod = 0;
						changeSelectedMod();
					}
					else if(controls.UI_UP || controls.UI_DOWN)
					{
						var lastHoldTime:Float = holdTime;
						holdTime += elapsed;
						if(holdTime > 0.5 && Math.floor(lastHoldTime * 8) != Math.floor(holdTime * 8)) changeSelectedMod(shiftMult * (controls.UI_UP ? -1 : 1));
					}

					else if(FlxG.mouse.pressed && !controls.mobileC && !gottaClickAgain)
					{
						var curMod:ModItem = modsGroup.members[curSelectedMod];
						if(curMod != null)
						{
							if(!holdingMod && FlxG.mouse.justMoved && FlxG.mouse.overlaps(curMod)) holdingMod = true;

							if(holdingMod)
							{
								var moved:Bool = false;
								for (i in centerMod-2...centerMod+3)
								{
									var mod = modsGroup.members[i];
									if(mod != null && mod.visible && FlxG.mouse.overlaps(mod) && curSelectedMod != i)
									{
										moveModToPosition(i);
										moved = true;
										break;
									}
								}
								
								if(!moved)
								{
									var factor:Float = -1;
									if(FlxG.mouse.y < bgList.y)
										factor = Math.abs(Math.max(0.2, Math.min(0.5, 0.5 - (bgList.y - FlxG.mouse.y) / 100)));
									else if(FlxG.mouse.y > bgList.y + bgList.height)
										factor = Math.abs(Math.max(0.2, Math.min(0.5, 0.5 - (FlxG.mouse.y - bgList.y - bgList.height) / 100)));
		
									if(factor >= 0)
									{
										holdingElapsed += elapsed;
										if(holdingElapsed >= factor)
										{
											holdingElapsed = 0;
											var newPos = curSelectedMod;
											if(FlxG.mouse.y < bgList.y) newPos--;
											else newPos++;
											moveModToPosition(Std.int(Math.max(0, Math.min(modsGroup.length - 1, newPos))));
										}
									}
								}
								curMod.x = FlxG.mouse.x - mouseOffsets.x;
								curMod.y = FlxG.mouse.y - mouseOffsets.y;
							}
						}
						
					}
					else if(FlxG.mouse.justReleased && !controls.mobileC && holdingMod)
					{
						holdingMod = false;
						holdingElapsed = 0;
						updateItemPositions();
					}
				}
			}

			if(lastMode == hoveringOnMods)
			{
				if(hoveringOnMods)
				{
					if(controls.UI_RIGHT_P)
					{
						hoveringOnMods = false;
						var button = getButton();
						button.ignoreCheck = button.onFocus = false;
						curSelectedButton = 0;
						changeSelectedButton();
					}
				}
				else 
				{
					if(controls.BACK)
					{
						hoveringOnMods = true;
						var button = getButton();
						button.ignoreCheck = button.onFocus = false;
						changeSelectedMod();
					}
					else if(controls.ACCEPT)
					{
						var button = getButton();
						if(button.onClick != null) button.onClick();
					}
					else if(curSelectedButton < 0)
					{
						if(controls.UI_UP_P)
						{
							switch(curSelectedButton)
							{
								case -2:
									curSelectedMod = 0;
									hoveringOnMods = true;
									var button = getButton();
									button.ignoreCheck = button.onFocus = false;
									changeSelectedMod();
								case -1:
									changeSelectedButton(-1);
							}
						}
						else if(controls.UI_DOWN_P)
						{
							switch(curSelectedButton)
							{
								case -2:
									changeSelectedButton(1);
								case -1:
									curSelectedMod = 0;
									hoveringOnMods = true;
									var button = getButton();
									button.ignoreCheck = button.onFocus = false;
									changeSelectedMod();
							}
						}
						else if(controls.UI_RIGHT_P)
						{
							var button = getButton();
							button.ignoreCheck = button.onFocus = false;
							curSelectedButton = 0;
							changeSelectedButton();
						}
					}
					else if(controls.UI_LEFT_P)
						changeSelectedButton(-1);
					else if(controls.UI_RIGHT_P)
						changeSelectedButton(1);
				}
			}
		}
		else
		{
			noModsSine += 180 * elapsed;
			noModsTxt.alpha = 1 - Math.sin((Math.PI * noModsSine) / 180);
			
			// Keep refreshing mods list every 2 seconds until you add a mod on the folder
			nextAttempt -= elapsed;
			if(nextAttempt < 0)
			{
				nextAttempt = 1;
				@:privateAccess
				Mods.updateModList();
				modsList = Mods.parseList();
				if(modsList.all.length > 0)
				{
					trace('mod(s) found! reloading');
					reload();
				}
			}
		}
		super.update(elapsed);
	}

	function changeSelectedButton(add:Int = 0)
	{
		var max = buttons.length - 1;
		
		var button = getButton();
		button.ignoreCheck = button.onFocus = false;

		curSelectedButton += add;
		if(curSelectedButton < -2)
			curSelectedButton = -2;
		else if(curSelectedButton > max)
			curSelectedButton = max;

		var button = getButton();
		button.ignoreCheck = button.onFocus = true;

		var curMod:ModItem = modsGroup.members[curSelectedMod];
		if(curMod != null) curMod.selectBg.visible = false;
		if(curSelectedButton < 0)
		{
			bgButtons.color = FlxColor.BLACK;
			bgButtons.alpha = 0.2;
		}
		else
		{
			bgButtons.color = FlxColor.WHITE;
			bgButtons.alpha = 0.8;
		}

		FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
	}

	function getButton()
	{
		switch(curSelectedButton)
		{
			case -2: return buttonReload;
			case -1: return buttonEnableAll.enabled ? buttonEnableAll : buttonDisableAll;
		}

		if(modsList.all.length < 1) return buttonReload; //prevent possible crash from my irresponsibility
		return buttons[Std.int(Math.max(0, Math.min(buttons.length-1, curSelectedButton)))];
	}

	function changeSelectedMod(add:Int = 0, isMouseWheel:Bool = false)
	{
		var max = modsList.all.length - 1;
		if(max < 0) return;

		if(hoveringOnMods)
		{
			var button = getButton();
			button.ignoreCheck = button.onFocus = false;
		}

		var lastSelected = curSelectedMod;
		curSelectedMod += add;

		var limited:Bool = false;
		if(curSelectedMod < 0)
		{
			curSelectedMod = 0;
			limited = true;
		}
		else if(curSelectedMod > max)
		{
			curSelectedMod = max;
			limited = true;
		}
		
		if(!controls.mobileC && !isMouseWheel && limited && Math.abs(add) == 1)
		{
			if(add < 0) // pressed up on first mod
			{
				curSelectedMod = lastSelected;
				hoveringOnMods = false;
				curSelectedButton = -1;
				changeSelectedButton();
				return;
			}
			else // pressed down on last mod
			{
				curSelectedMod = lastSelected;
				hoveringOnMods = false;
				curSelectedButton = -2;
				changeSelectedButton();
				return;
			}
		}
		
		holdingMod = false;
		holdingElapsed = 0;
		gottaClickAgain = true;
		updateModDisplayData();
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
		
		if(hoveringOnMods)
		{
			var curMod:ModItem = modsGroup.members[curSelectedMod];
			if(curMod != null) curMod.selectBg.visible = true;
			bgButtons.color = FlxColor.BLACK;
			bgButtons.alpha = 0.2;
		}
	}

	function updateModDisplayData()
	{
		var curMod:ModItem = modsGroup.members[curSelectedMod];
		if(curMod == null) return;

		FlxTween.cancelTweensOf(bg);
		FlxTween.color(bg, 1, bg.color, curMod.bgColor);

		if(Math.abs(centerMod - curSelectedMod) > 2)
		{
			if(centerMod < curSelectedMod)
				centerMod = curSelectedMod - 2;
			else centerMod = curSelectedMod + 2;
		}
		updateItemPositions();

		icon.loadGraphic(curMod.icon.graphic, true, 150, 150);
		icon.antialiasing = curMod.icon.antialiasing;

		if(curMod.totalFrames > 0)
		{
			icon.animation.add("icon", [for (i in 0...curMod.totalFrames) i], curMod.iconFps);
			icon.animation.play("icon");
			icon.animation.curAnim.curFrame = curMod.icon.animation.curAnim.curFrame;
		}

		if(modName.scaleX != 0.8) modName.setScale(0.8);
		modName.text = curMod.name;
		var newScale = Math.min(620 / (modName.width / 0.8), 0.8);
		modName.setScale(newScale, Math.min(newScale * 1.35, 0.8));
		modName.y = modNameInitialY - (modName.height / 2);
		modRestartText.visible = curMod.mustRestart;
		modDesc.text = curMod.desc;

		for (button in buttons) if(button.focusChangeCallback != null) button.focusChangeCallback(button.onFocus);
		settingsButton.enabled = (curMod.settings != null && curMod.settings.length > 0);
	}

	var centerMod:Int = 2;
	function updateItemPositions()
	{
		var maxVisible = Math.max(4, centerMod + 2);
		var minVisible = Math.max(0, centerMod - 2);
		for (i => mod in modsGroup.members)
		{
			if(mod == null)
			{
				trace('Mod #$i is null, maybe it was ' + modsList.all[i]);
				continue;
			}

			mod.visible = (i >= minVisible && i <= maxVisible);
			mod.x = bgList.x + 5;
			mod.y = bgList.y + (86 * (i - centerMod + 2)) + 5;
			
			mod.alpha = 0.6;
			if(i == curSelectedMod) mod.alpha = 1;
			mod.selectBg.visible = (i == curSelectedMod && hoveringOnMods);
		}
	}

	var waitingToRestart:Bool = false;
	function moveModToPosition(?mod:String = null, position:Int = 0)
	{
		if(mod == null) mod = modsList.all[curSelectedMod];
		if(position >= modsList.all.length) position = 0;
		else if(position < 0) position = modsList.all.length-1;

		trace('Moved mod $mod to position $position');
		var id:Int = modsList.all.indexOf(mod);
		if(position == id) return;

		var curMod:ModItem = modsGroup.members[id];
		if(curMod == null) return;

		if(curMod.mustRestart || modsGroup.members[position].mustRestart) waitingToRestart = true;

		modsGroup.remove(curMod, true);
		modsList.all.remove(mod);
		//if(position > id) position--;
		modsGroup.insert(position, curMod);
		modsList.all.insert(position, mod);

		curSelectedMod = position;
		updateModDisplayData();
		updateItemPositions();
		
		if(!hoveringOnMods)
		{
			var curMod:ModItem = modsGroup.members[curSelectedMod];
			if(curMod != null) curMod.selectBg.visible = false;
		}
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
	}

	function checkToggleButtons()
	{
		buttonEnableAll.visible = buttonEnableAll.enabled = buttonEnableAll.active = modsList.disabled.length > 0;
		buttonDisableAll.visible = buttonDisableAll.enabled = buttonDisableAll.active = !buttonEnableAll.visible;
	}

	function reload()
	{
		saveTxt();
		FlxG.autoPause = ClientPrefs.data.autoPause;
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		var curMod:ModItem = modsGroup.members[curSelectedMod];
		MusicBeatState.switchState(new ModsMenuState(curMod != null ? curMod.folder : null));
	}
	
	function saveTxt()
	{
		var fileStr:String = '';
		for (mod in modsList.all)
		{
			if(mod.trim().length < 1) continue;

			if(fileStr.length > 0) fileStr += '\n';

			var on = '1';
			if(modsList.disabled.contains(mod)) on = '0';
			fileStr += '$mod|$on';
		}

		var path:String = #if android StorageUtil.getExternalStorageDirectory() + #else Sys.getCwd() + #end 'modsList.txt';
		File.saveContent(path, fileStr);
		Mods.parseList();
		Mods.loadTopMod();
	}
}

class ModItem extends FlxSpriteGroup
{
	public var selectBg:FlxSprite;
	public var icon:FlxSprite;
	public var text:FlxText;
	public var totalFrames:Int = 0;

	// options
	public var name:String = 'Unknown Mod';
	public var desc:String = 'No description provided.';
	public var iconFps:Int = 10;
	public var bgColor:FlxColor = 0xFF665AFF;
	public var pack:Dynamic = null;
	public var folder:String = 'unknownMod';
	public var mustRestart:Bool = false;
	public var settings:Array<Dynamic> = null;

	public function new(folder:String)
	{
		super();

		this.folder = folder;
		pack = Mods.getPack(folder);

		var path:String = Paths.mods('$folder/data/settings.json');
		if(FileSystem.exists(path))
		{
			try
			{
				//trace('trying to load settings: $folder');
				settings = tjson.TJSON.parse(File.getContent(path));
			}
			catch(e:Dynamic)
			{
				var errorTitle = 'Mod name: ' + Mods.currentModDirectory;
				var errorMsg = 'An error occurred: $e';
				CoolUtil.showPopUp(errorMsg, errorTitle);
			}
		}

		selectBg = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		selectBg.alpha = 0.8;
		selectBg.visible = false;
		add(selectBg);

		icon = new FlxSprite(5, 5);
		icon.antialiasing = ClientPrefs.data.antialiasing;
		add(icon);

		text = new FlxText(95, 38, 230, "", 16);
		text.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		text.borderSize = 2;
		text.y -= Std.int(text.height / 2);
		add(text);

		var isPixel = false;
		var file:String = Paths.mods('$folder/pack.png');
		if (!FileSystem.exists(file))
		{
			file = Paths.mods('$folder/pack-pixel.png');
			isPixel = true;
		}
		
		var bmp:BitmapData = null;
		if (FileSystem.exists(file)) bmp = BitmapData.fromFile(file);
		else isPixel = false;

		if(FileSystem.exists(file))
		{
			icon.loadGraphic(Paths.cacheBitmap(file, bmp), true, 150, 150);
			if(isPixel) icon.antialiasing = false;
		}
		else icon.loadGraphic(Paths.image('unknownMod'), true, 150, 150);
		icon.scale.set(0.5, 0.5);
		icon.updateHitbox();
		
		this.name = folder;
		if(pack != null)
		{
			if(pack.name != null) this.name = pack.name;
			if(pack.description != null) this.desc = pack.description;
			if(pack.iconFramerate != null) this.iconFps = pack.iconFramerate;
			if(pack.color != null)
			{
				this.bgColor = FlxColor.fromRGB(pack.color[0] != null ? pack.color[0] : 170,
											  pack.color[1] != null ? pack.color[1] : 0,
											  pack.color[2] != null ? pack.color[2] : 255);
			}
			this.mustRestart = (pack.restart == true);
		}
		text.text = this.name;

		if(bmp != null)
		{
			totalFrames = Math.floor(bmp.width / 150) * Math.floor(bmp.height / 150);
			icon.animation.add("icon", [for (i in 0...totalFrames) i], iconFps);
			icon.animation.play("icon");
		}
		selectBg.scale.set(width + 5, height + 5);
		selectBg.updateHitbox();
	}
}

class MenuButton extends FlxSpriteGroup
{
	public var bg:FlxSprite;
	public var textOn:Alphabet;
	public var textOff:Alphabet;
	public var icon:FlxSprite;
	public var onClick:Void->Void = null;
	public var enabled(default, set):Bool = true;
	public function new(x:Float, y:Float, width:Int, height:Int, ?text:String = null, ?img:FlxGraphic = null, onClick:Void->Void = null, animWidth:Int = 0, animHeight:Int = 0)
	{
		super(x, y);
		
		bg = FlxSpriteUtil.drawRoundRect(new FlxSprite().makeGraphic(width, height, FlxColor.TRANSPARENT), 0, 0, width, height, 15, 15, FlxColor.WHITE);
		bg.color = FlxColor.BLACK;
		add(bg);

		if(text != null)
		{
			textOn = new Alphabet(0, 0, "", false);
			textOn.setScale(0.6);
			textOn.text = text;
			textOn.alpha = 0.6;
			textOn.visible = false;
			centerOnBg(textOn);
			textOn.y -= 30;
			add(textOn);
			
			textOff = new Alphabet(0, 0, "", true);
			textOff.setScale(0.52);
			textOff.text = text;
			textOff.alpha = 0.6;
			centerOnBg(textOff);
			add(textOff);
		}
		else if(img != null)
		{
			icon = new FlxSprite();
			if(animWidth > 0 || animHeight > 0) icon.loadGraphic(img, true, animWidth, animHeight);
			else icon.loadGraphic(img);
			centerOnBg(icon);
			add(icon);
		}

		this.onClick = onClick;
		setButtonVisibility(false);
	}

	public var focusChangeCallback:Bool->Void = null;
	public var onFocus(default, set):Bool = false;
	public var ignoreCheck:Bool = false;
	private var _needACheck:Bool = false;
	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if(!enabled)
		{
			onFocus = false;
			return;
		}

		if (Controls.instance.mobileC) {
			if(!ignoreCheck)
				onFocus = TouchUtil.overlaps(this);

			if(onFocus && TouchUtil.justReleased)
				onFocus = false;

			if(onFocus && onClick != null && TouchUtil.justPressed)
				onClick();

			if(_needACheck) {
				_needACheck = false;
				setButtonVisibility(TouchUtil.overlaps(this));
			}
		} else {
			if(!ignoreCheck && !Controls.instance.controllerMode && (FlxG.mouse.justPressed || FlxG.mouse.justMoved) && FlxG.mouse.visible)
				onFocus = FlxG.mouse.overlaps(this);
			
			if(onFocus && onClick != null && FlxG.mouse.justPressed)
				onClick();

			if(_needACheck) {
				_needACheck = false;
				if(!Controls.instance.controllerMode)
					setButtonVisibility(FlxG.mouse.overlaps(this));
			}
		}
	}

	function set_onFocus(newValue:Bool)
	{
		var lastFocus:Bool = onFocus;
		onFocus = newValue;
		if(onFocus != lastFocus && enabled) setButtonVisibility(onFocus);
		return newValue;
	}

	function set_enabled(newValue:Bool)
	{
		enabled = newValue;
		setButtonVisibility(false);
		alpha = enabled ? 1 : 0.4;

		_needACheck = enabled;
		return newValue;
	}

	public function setButtonVisibility(focusVal:Bool)
	{
		alpha = 1;
		bg.color = focusVal ? FlxColor.WHITE : FlxColor.BLACK;
		bg.alpha = focusVal ? 0.8 : 0.6;

		var focusAlpha = focusVal ? 1 : 0.6;
		if(textOn != null && textOff != null)
		{
			textOn.alpha = textOff.alpha = focusAlpha;
			textOn.visible = focusVal;
			textOff.visible = !focusVal;
		}
		else if(icon != null)
		{
			icon.alpha = focusAlpha;
			icon.color = focusVal ? FlxColor.BLACK : FlxColor.WHITE;
		}

		if(!enabled) alpha = 0.4;
		if(focusChangeCallback != null) focusChangeCallback(focusVal);
	}

	public function centerOnBg(spr:FlxSprite)
	{
		spr.x = bg.width/2 - spr.width/2;
		spr.y = bg.height/2 - spr.height/2;
	}
}
