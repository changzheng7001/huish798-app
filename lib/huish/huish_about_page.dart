// huish/huish_about_page.dart —— 关于界面说明 + 免责声明。
// 参考原掌上华电的"关于"结构：版本信息 + 功能说明 + 免责声明。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme.dart';
import '../../widgets/glass_background.dart';
import '../../widgets/glass_snackbar.dart';
import 'huish_disclaimer_page.dart';

/// 本项目开源地址（与 GitHub 仓库保持一致）。
const String _kRepoUrl = 'https://github.com/changzheng7001/huish798-app';

/// 参考项目「掌上华电」的开源地址。
const String _kRefUrl = 'https://github.com/YechoY/Ncepu-Assistant';

/// 源头项目「huish」的开源地址（存在版本号 bug，无法直接使用）。
const String _kHuishUrl = 'https://github.com/KazemiyaMione/huish';

/// 源头项目的社区修复版「798v6.0.0」。
const String _kFixUrl = 'https://github.com/QYNU11/798v6.0.0';

// 生态相关项目（与 GitHub README「参考项目」保持一致）。
/// 饮水 + 积分任务客户端（WaterWidget），维护中。
const String _kLifeUrl = 'https://github.com/nocookies111/life-798';
/// 独立重制客户端，适配最新版，较活跃。
const String _kSmartUrl = 'https://github.com/wu-shanglin/Smartlife798';
/// 客户端（已停更）。
const String _kIlifeUrl = 'https://github.com/ilife798/ilife798';
/// 客户端（已停更）。
const String _kNotunUrl = 'https://github.com/NotUNperson/ilife798';
/// 积分获取工具（已停更）。
const String _kScoreUrl = 'https://github.com/ISUNCY/ilife798_score_get';
/// 客户端（已停更）。
const String _kSsbbUrl = 'https://github.com/ssssbbbbg/ilife798';
/// 饭卡 / 一卡通查询（2022 停更）。
const String _kZjhUrl = 'https://github.com/egdw/ZJHZCC_QUERY_MEAL_CARD';

class HuishAboutPage extends ConsumerWidget {
  const HuishAboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final disclaimer = ref.watch(disclaimerStateProvider);
    final disAgreed = disclaimer != DisclaimerState.agreed;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: GlassBackground(child: const SizedBox.shrink()),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: kPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        '关于',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: kInk,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _sectionCard(
                  children: [
                    _sectionTitle('关于本应用'),
                    const SizedBox(height: 10),
                    const _BodyText(
                      '「喝在西皮」是一款通过豆包任务（Vibe Coding，AI 协作式开发）'
                      '开发的校园饮水服务客户端。它几乎就是照搬开源项目「掌上华电」'
                      '的取水部分，将其独立出来；应室长的要求重新设计了应用图标，'
                      '并将应用的色调与图标颜色对齐颗粒度；同时尝试进一步液态玻璃化'
                      '（变化不大，效果差强人意）。此外在消费记录中加入了跳转至'
                      '相应设备的功能。应用对接云哆啦科技有限公司的 ilife / CLOUDORA'
                      '饮水设备接口。这也是作者第一次以 Vibe Coding 方式开发 Flutter'
                      '项目（此前仅用豆包做过网页套壳的教务查询 App），整体更偏'
                      '学习与尝试性质。',
                    ),
                    const SizedBox(height: 12),
                    _kv('版本', kHuishVersion),
                    _kv('包名', 'com.huish798.app'),
                    _kv('开发者', 'changzheng7001'),
                    _kv('服务提供方', '云哆啦科技'),
                    _kv('数据接口', 'i.ilife798.com'),
                  ],
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  children: [
                    _sectionTitle('近期更新（v20–v32）'),
                    const SizedBox(height: 10),
                    const _BodyText(
                      '1. 登录：官方给登录接口加了客户端签名校验，缺签名时会伪装成'
                      '「请升级最新版应用」。v32 起按上游开源实现补齐了签名算法与'
                      '验证码会话（cookie），手机号＋短信验证码可直接登录；盐值若被'
                      '官方更换会提示「验签失败」，此时改用 v23 起提供的「Token 登录」'
                      '（粘贴官方 App 已登录的 token）即可。',
                    ),
                    const _BodyText(
                      '2. 界面：已移除全部横屏适配，应用固定竖屏，旋转手机不会再出现'
                      '错乱的横屏布局。',
                    ),
                    const _BodyText(
                      '3. 交互：设备卡片右侧的「取水 / 结束」现在是独立按钮，点击可直接'
                      '启停（点卡片其他位置仍进入设备详情页）；请求期间按钮转圈并禁用，'
                      '避免连点重复创建会话；操作完成后列表状态会立即刷新。',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  children: [
                    _sectionTitle('参考与开源'),
                    const SizedBox(height: 10),
                    const _BodyText(
                      '本项目几乎就是照搬开源项目「掌上华电」（Ncepu-Assistant）：'
                      '将其中取水部分独立出来，再做了一些细微修改：',
                    ),
                    const SizedBox(height: 6),
                    _openLink(context, '掌上华电', _kRefUrl),
                    const SizedBox(height: 10),
                    const _BodyText(
                      '取水逻辑亦参考了源头项目「huish」（因版本号 bug 无法直接使用）：',
                    ),
                    const SizedBox(height: 6),
                    _openLink(context, '源头项目', _kHuishUrl),
                    const SizedBox(height: 12),
                    const _BodyText(
                      '本项目源码已开源，仅供学习交流。如果你也想打造类似的饮水服务客户端，'
                      '可以参考这份源码，并结合豆包任务（Vibe Coding）按自己的需求'
                      '进行调整：',
                    ),
                    const SizedBox(height: 6),
                    _openLink(context, '本项目源码', _kRepoUrl),
                    const SizedBox(height: 12),
                    const _BodyText(
                      '当然了，由于本项目完全是豆包生成的，再加上作者几乎没有编程基础'
                      '与相关知识，如果你不信任豆包生成的代码，大可以绕过这个'
                      '「屎山代码」，直接从上层开源方案入手修改——差别应该不会太大。'
                      '去尝试 Vibe Coding，去定制属于自己的功能吧！😄',
                    ),
                    const SizedBox(height: 10),
                    const _BodyText('也可以直接参考这些开源方案：'),
                    const SizedBox(height: 6),
                    _openLink(context, '修复版 798v6.0.0', _kFixUrl),
                    const SizedBox(height: 8),
                    const _BodyText('更多生态项目（与 GitHub README 保持一致）：'),
                    const SizedBox(height: 6),
                    _openLink(context, '饮水+积分任务客户端', _kLifeUrl),
                    const SizedBox(height: 8),
                    _openLink(context, '独立重制客户端', _kSmartUrl),
                    const SizedBox(height: 8),
                    _openLink(context, '客户端（已停更）', _kIlifeUrl),
                    const SizedBox(height: 8),
                    _openLink(context, '客户端（已停更）', _kNotunUrl),
                    const SizedBox(height: 8),
                    _openLink(context, '积分获取工具（已停更）', _kScoreUrl),
                    const SizedBox(height: 8),
                    _openLink(context, '客户端（已停更）', _kSsbbUrl),
                    const SizedBox(height: 8),
                    _openLink(context, '饭卡查询（2022 停更）', _kZjhUrl),
                  ],
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  children: [
                    _sectionTitle('待完善功能'),
                    const SizedBox(height: 10),
                    const _BodyText(
                      '1. 反复点击取水后，部分设备会提示「当前设备正在使用」而无法启动'
                      '（客户端与服务端状态判定脱节）。v25~v29 已做缓解：启动前先查状态、'
                      '启停按钮防连点、操作后即时刷新列表；服务端占用判定本身仍未修复。',
                    ),
                    const _BodyText(
                      '2. 通过手机 NFC 一键启动对应饮水设备（已预留通道，暂未接入）。',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  children: [
                    _sectionTitle('致谢'),
                    const SizedBox(height: 10),
                    const _BodyText(
                      '本项目几乎就是照搬「掌上华电」（Ncepu-Assistant）：将其中取水部分'
                      '直接独立出来，再做了一些细微修改。其界面清爽、操作逻辑方便，'
                      '解决了作者一直想解决的问题，特此致敬。',
                    ),
                    const _BodyText(
                      '同时感谢源头项目「huish798」（取水逻辑参考）及其社区修复版'
                      '「798v6.0.0」。',
                    ),
                    const _BodyText(
                      '应用名称「喝在西皮」由室长 Tianze 提供，应用图标也由室长 Tianze'
                      '通过 ChatGPT 生成，特此致谢。',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  children: [
                    _sectionTitle('关于刷积分'),
                    const SizedBox(height: 10),
                    const _BodyText(
                      '本应用不会加入刷积分相关功能：能够去除广告、便捷取水，已经足够；'
                      '刷积分会加大对官方利益的侵害，故不内置。',
                    ),
                    const _BodyText(
                      '不过作为 Vibe Coding 学习项目，这也是一个可探索的方向——如果你'
                      '感兴趣，可自行尝试实现（参考 huish798 等项目），请在合法合规的'
                      '前提下探索。',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  children: [
                    _sectionTitle('免责声明'),
                    const SizedBox(height: 10),
                    const _BodyText(
                      '1. 本应用为个人 / 学习用途的第三方客户端，非官方产品，与'
                      '云哆啦科技有限公司及其关联方、学校无任何关联，不代表官方立场。',
                    ),
                    const _BodyText(
                      '2. 应用通过公开接口协议与饮水服务交互，官方升级协议可能导致'
                      '部分功能暂时失效，请以官方 App 为准。',
                    ),
                    const _BodyText(
                      '3. 请合理使用本应用，不得用于任何商业用途或违反校规校纪的行为。'
                      '账号安全、充值消费等均以官方服务为准，因使用本应用产生的'
                      '任何损失由使用者自行承担。',
                    ),
                    const _BodyText(
                      '4. 应用会通过官方接口读取您的账户、账单与设备信息用于展示，'
                      '数据存储于本机，不会上传至任何第三方服务器。',
                    ),
                    const _BodyText(
                      '5. 如涉及相关权利问题，请通过开源仓库 Issues 反馈，我们会配合处理。',
                    ),
                    const SizedBox(height: 8),
                    // 同意/不同意是逻辑上的切换：点击同一入口在「同意 ↔ 不同意」间切换。
                    // 不同意时应用将不可用（不退出 App），再次点击即可恢复同意。
                    GestureDetector(
                      onTap: () {
                        if (disAgreed) {
                          DisclaimerStore.agree();
                          ref
                              .read(disclaimerStateProvider.notifier)
                              .state = DisclaimerState.agreed;
                          showGlassSnackBar(
                            context,
                            '已同意免责声明，应用可正常使用',
                          );
                        } else {
                          DisclaimerStore.disagree();
                          ref
                              .read(disclaimerStateProvider.notifier)
                              .state = DisclaimerState.disagreed;
                          showGlassSnackBar(
                            context,
                            '已切换为不同意，应用将不可用（不退出）',
                          );
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: disAgreed
                              ? const Color(0xFFB85450).withValues(alpha: 0.08)
                              : kPrimary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              disAgreed
                                  ? Icons.radio_button_unchecked
                                  : Icons.check_circle,
                              size: 16,
                              color: disAgreed
                                  ? const Color(0xFFB85450)
                                  : kPrimary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                disAgreed
                                    ? '当前未同意 · 点击同意上述免责声明'
                                    : '我已阅读并同意上述免责声明',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: disAgreed
                                      ? const Color(0xFFB85450)
                                      : kInk,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.sync_rounded,
                              size: 14,
                              color: kTextMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '点击上方区域可在「同意 / 不同意」间切换；不同意时应用将不可用（不退出 App），再次点击即可恢复。',
                      style: TextStyle(fontSize: 11, color: kTextMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _sectionTitle(String s) => Text(
    s,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w800,
      color: kInk,
    ),
  );

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        SizedBox(
          width: 68,
          child: Text(k, style: const TextStyle(fontSize: 13, color: kTextMuted)),
        ),
        Expanded(
          child: Text(
            v,
            style: const TextStyle(fontSize: 13, color: kTextMain),
          ),
        ),
      ],
    ),
  );

  /// 点击直接跳转到对应页面的地址块。
  Widget _openLink(BuildContext context, String label, String url) {
    return GestureDetector(
      onTap: () => _launch(context, url),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: kPrimary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.link_rounded, size: 17, color: kPrimary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                url.replaceFirst('https://', ''),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: kPrimary,
                ),
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: kPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launch(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      showGlassSnackBar(context, '无法打开链接，请检查网络');
    }
  }
}

class _BodyText extends StatelessWidget {
  final String text;
  const _BodyText(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          height: 1.6,
          color: kTextMain.withValues(alpha: 0.85),
        ),
      ),
    );
  }
}
