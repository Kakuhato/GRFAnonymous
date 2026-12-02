import 'requestUtils.dart';

class SignInRecord {
  const SignInRecord(this.todaySigned, this.signedCount, this.repairRemain,
      this.days, this.totalDays, this.serverDate);

  final bool todaySigned;
  final int signedCount;
  final int repairRemain;
  final List<SignInDay> days;
  final int totalDays;
  final DateTime? serverDate;

  bool isNextReward(int day) {
    if (day != signedCount + 1 || day > totalDays) return false;
    // 月末仍可领取今天的奖励，但明天已进入新的签到月份。
    return !todaySigned || serverDate?.day != totalDays;
  }

  static Future<SignInRecord> load() async {
    final response = await DioInstance.instance().post(
      path: 'https://gf2-bbs-api.exiliumgf.com/community/task/sign_in_record',
      data: <String, dynamic>{},
    );
    return SignInRecord.fromData(response.data['data']);
  }

  factory SignInRecord.fromData(dynamic data, {DateTime? fallbackDate}) {
    final normal = data?['normal'];
    if (normal is! Map || normal['today_signed'] is! bool ||
        normal['signed_count'] is! int || normal['repair_remain'] is! int ||
        normal['days'] is! List || normal['total_days'] is! int) {
      throw const FormatException('签到记录格式异常');
    }
    return SignInRecord(normal['today_signed'], normal['signed_count'],
      normal['repair_remain'], [
        for (final day in normal['days']) SignInDay.fromJson(day),
      ], normal['total_days'], DateTime.tryParse('${data['now_time']}') ?? fallbackDate);
  }
}

class SignInDay {
  SignInDay.fromJson(Map json)
      : day = json['day'], name = json['item_name'], image = json['item_pic'],
        count = json['item_count'], signed = json['is_signed'];

  final int day;
  final String name;
  final String image;
  final int count;
  final bool signed;
}
