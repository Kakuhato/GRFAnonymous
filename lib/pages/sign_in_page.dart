import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:oktoast/oktoast.dart';

import '../pageRequest/request_failure.dart';
import '../pageRequest/sign_in_record.dart';
import '../ui/uiSizeUtil.dart';
import 'widgets/request_error_view.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, required this.loadRecord, required this.signIn});

  final Future<SignInRecord> Function() loadRecord;
  final Future<SignInRecord> Function(SignInRecord) signIn;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  late Future<SignInRecord> _record;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _record = widget.loadRecord();
  }

  void _reload() {
    setState(() {
      _record = widget.loadRecord();
    });
  }

  Future<void> _tapReward(SignInRecord record, int day) async {
    if (_submitting || !record.isNextReward(day)) return;
    if (record.todaySigned) {
      showToast('今日已经签到');
      return;
    }
    setState(() => _submitting = true);
    try {
      final updated = await widget.signIn(record);
      if (mounted) setState(() {
        _record = Future.value(updated);
      });
    } catch (error) {
      if (mounted) {
        RequestFailure.notify(error);
        // 超时也可能已经领取成功，重新读取记录后再开放点击。
        _reload();
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: UiSizeUtil.headerHeight,
          title: const Text('每日签到'),
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: UiSizeUtil.headerFontSize,
          ),
          centerTitle: true,
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          iconTheme: IconThemeData(color: Colors.white, size: UiSizeUtil.topIconSize),
        ),
        body: SafeArea(child: FutureBuilder<SignInRecord>(
          future: _record,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return RequestErrorView(error: snapshot.error!, onRetry: _reload);
            }
            final record = snapshot.requireData;
            return Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('本月已签到 ${record.signedCount} 天'),
                    Text('可补签 ${record.repairRemain} 次'),
                  ]),
                  const SizedBox(height: 12),
                  Expanded(child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4, crossAxisSpacing: 6, mainAxisSpacing: 6,
                      mainAxisExtent: 88,
                    ),
                    itemCount: record.days.length,
                    itemBuilder: (_, index) {
                      final day = record.days[index];
                      final next = record.isNextReward(day.day);
                      return _RewardTile(
                        day: day,
                        overlay: !next ? null : record.todaySigned
                            ? const Color(0x554A90B8) : const Color(0x55FF9800),
                        label: !next ? null : record.todaySigned ? '明天可领'
                            : _submitting ? '签到中…' : '点击签到',
                        onTap: next && !_submitting ? () => _tapReward(record, day.day) : null,
                      );
                    },
                  )),
                ]),
              ),
            ));
          },
        )),
      ),
    );
  }
}

class _RewardTile extends StatelessWidget {
  const _RewardTile({required this.day,
    this.overlay, this.label, this.onTap});
  final SignInDay day;
  final Color? overlay;
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const badgeText = TextStyle(color: Color(0xFFFFFBF3), fontSize: 11,
      fontWeight: FontWeight.bold, height: 1);
    return Tooltip(
      message: '${day.name} ×${day.count}${day.signed ? '（已签到）' : ''}',
      child: GestureDetector(onTap: onTap, child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(4)),
        child: Stack(fit: StackFit.expand, children: [
          Center(child: CachedNetworkImage(imageUrl: day.image, width: 50, height: 50,
            fit: BoxFit.contain, errorWidget: (_, __, ___) => const Icon(Icons.card_giftcard))),
          if (day.signed) const ColoredBox(color: Color(0x88727D81),
            child: Align(alignment: Alignment.topRight,
              child: Icon(Icons.check, color: Colors.white))),
          if (overlay != null) ColoredBox(color: overlay!),
          Positioned(top: 0, left: 0, child: ClipPath(
            clipper: const _DayCornerClipper(),
            child: ColoredBox(color: const Color(0xFFE5DBCA), child: Padding(
              padding: const EdgeInsets.fromLTRB(3, 3, 19, 19),
              child: Text(day.day.toString().padLeft(2, '0'),
                style: badgeText.copyWith(color: const Color(0xFF504538))),
            )),
          )),
          Positioned(bottom: 0, right: 0, child: ColoredBox(
            color: const Color(0xFF5A5147),
            child: Padding(padding: const EdgeInsets.all(3),
              child: Text('${day.count}', style: badgeText)),
          )),
          if (label != null) Center(child: DecoratedBox(
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.65),
              borderRadius: BorderRadius.circular(3)),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(label!, style: const TextStyle(color: Colors.white, fontSize: 12))),
          )),
        ]),
      )),
    );
  }
}

class _DayCornerClipper extends CustomClipper<Path> {
  const _DayCornerClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_DayCornerClipper oldClipper) => false;
}
