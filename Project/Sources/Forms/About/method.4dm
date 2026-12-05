// About — Information card (the FileMaker launcher's About / Information page).

Case of 
	: (FORM Event.code=On Load)
		var $settings : cs.SettingsEntity
		$settings:=CreateSettings(New object)
		Form.appName:=$settings.systemTitle+" — 4D port"
		
		var $build : Integer
		var $sys : Object
		$sys:=System info
		Form.appVersion:="4D "+String(Application version($build))+" build "+String($build)+" ・ "+String($sys.osVersion)+" ・ "+String($sys.processor)
		
		var $cr : Text
		$cr:=Char(13)
		var $text : Text
		$text:="オリジナル：Claris FileMaker サンプルアプリ 0116「健康管理」"+$cr
		$text:=$text+"作成：株式会社スプラッシュ（Claris サンプルアプリ集）"+$cr
		$text:=$text+"原典：https://content.claris.com/jpapps/0116"+$cr+$cr
		$text:=$text+"FileMaker アプリを 4D 21.2 LTS に移植した学習用サンプルです。レイアウト・スクリプト・計算フィールドは 4D のフォーム・メソッド・クラスに置き換えています。"+$cr+$cr
		$text:=$text+"オリジナルの作者・配布元による承認や保証を示すものではありません。"+$cr+$cr
		$text:=$text+"データ：Resources/sampleData.json（初回起動時に投入。日付は本日に合わせて移動します）"
		Form.infoText:=$text
End case 
