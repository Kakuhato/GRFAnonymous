import 'request_failure.dart';
import 'sign_in_record.dart';
import 'package:grfanonymous/pageRequest/requestUtils.dart';
import 'package:dio/dio.dart';
import 'package:oktoast/oktoast.dart';

class LikeAndFollow {
  bool isSignIn = false;
  int _signInRevision = 0;

  Future<bool> like(String id) => runRequestAction('like:$id', () async {
    Response response = await DioInstance.instance().get(
      path: "/community/topic/like/$id",
      param: {"id": id},
    );

    if (response.data["Code"] == 0) {
      return true;
    } else {
      return false;
    }
  });

  Future<SignInRecord> getSignInRecord() async {
    final revision = ++_signInRevision;
    final record = await SignInRecord.load();
    if (revision == _signInRevision) isSignIn = record.todaySigned;
    return record;
  }

  Future<SignInRecord> doSignIn(SignInRecord current) async {
    if (current.todaySigned || isSignIn) {
      showToast('今日已经签到');
      return getSignInRecord();
    }
    final response = await DioInstance.instance().post(
      path: 'https://gf2-bbs-api.exiliumgf.com/community/task/common_sign_in',
      data: <String, dynamic>{},
    );
    final body = response.data;
    if ('${body['Code']}' == '30010') {
      isSignIn = true;
      showToast('今日已经签到');
      return getSignInRecord();
    }
    final record = SignInRecord.fromData(body['data'], fallbackDate: current.serverDate);
    _signInRevision++;
    isSignIn = record.todaySigned;
    showToast(body['data']['normal_success'] == true ? '签到成功' :
        record.todaySigned ? '今日已经签到' : '本次未签到');
    return record;
  }

  Future<bool> follow(int userID) => runRequestAction('follow:$userID', () async {
    Response response = await DioInstance.instance()
        .get(path: "/community/member/follow/$userID");
    if (response.data["Code"] == 0) {
      showToast(response.data["Message"]);
      return true;
    } else {
      showToast("操作失败");
      return false;
    }
  });

  Future<bool> share(String id) => runRequestAction('share:$id', () async {
    Response response = await DioInstance.instance().get(
      path: "/community/topic/share/$id",
      param: {"id": id},
    );
    if (response.data != null && response.data["Code"] == 0) {
      return true;
    } else {
      showToast(response.data["Message"]);
      return false;
    }
  });
}
