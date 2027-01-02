
import common from '@ohos.app.ability.common';
import { FlutterPage } from '@ohos/flutter_ohos'

let storage = LocalStorage.getShared()
const EVENT_BACK_PRESS = 'EVENT_BACK_PRESS'

@Entry(storage)
@Component
struct Index {
  private context = getContext(this) as common.UIAbilityContext
  @LocalStorageLink('viewId') viewId: string = "";
  // 冷启动的果冻启动片由 ArkUI 原生 Video 在窗口出现时立刻播放，不等 Flutter
  // 引擎起来：第一帧就是花，随后花→∞→图标→标语一气呵成，不再先停在静态海报上。
  // 同一进程里只播一次（旋转/重建页面不重播）；播放完、出错或点一下都会收起。
  @StorageLink('dahosLaunchPlayed') launchPlayed: boolean = false;
  private launchVideo: VideoController = new VideoController();

  // 从点开图标到 Flutter 画出第一帧，屏幕始终是启动片的首帧海报（蓝花+粉心）：
  // 先由增强启动页（profile/start_window.json）全屏展示，Flutter 引擎初始化期间由
  // FlutterPage 的 splashScreenView 接着展示同一张图，第一帧 Flutter 画面就是同一张
  // 海报，之后无缝进入视频。不会出现浅色页、应用图标或白屏。
  @Builder
  dahosLaunchPoster() {
    Image($r('app.media.start_window_bg'))
      .width('100%')
      .height('100%')
      .objectFit(ImageFit.Cover)
      .align(Alignment.Center)
  }

  build() {
    Stack() {
      FlutterPage({ viewId: this.viewId, splashScreenView: this.dahosLaunchPoster })
      if (!this.launchPlayed) {
        Video({
          src: $rawfile('launch/dahos_skeuomorphic_launch.mp4'),
          previewUri: $r('app.media.start_window_bg'),
          controller: this.launchVideo,
        })
          .width('100%')
          .height('100%')
          .autoPlay(true)
          .muted(true)
          .controls(false)
          .loop(false)
          .objectFit(ImageFit.Cover)
          .onPrepared(() => {
            this.launchVideo.start();
          })
          .onFinish(() => {
            this.launchPlayed = true;
          })
          .onError(() => {
            this.launchPlayed = true;
          })
          .onClick(() => {
            this.launchVideo.pause();
            this.launchPlayed = true;
          })
      }
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Center)
  }

  onBackPress(): boolean {
    this.context.eventHub.emit(EVENT_BACK_PRESS)
    return true
  }
}
