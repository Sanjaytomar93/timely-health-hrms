class OpCustomerEndpoints {
  const OpCustomerEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String getAllReferralContacts({
    required String type,
    int page = 1,
    int limit = 10,
    String search = '',
    String status = '',
    String month = '',
    int tzOffset = -330,
  }) {
    final params = <String, String>{
      'type': type,
      'page': '$page',
      'limit': '$limit',
      'tzOffset': '$tzOffset',
    };
    if (search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (status.trim().isNotEmpty) {
      params['status'] = status.trim();
    }
    if (month.trim().isNotEmpty) {
      params['month'] = month.trim();
    }
    return Uri.parse('$_base/referralcontacts/getallreferralcontacts')
        .replace(queryParameters: params)
        .toString();
  }

  static String updateReferralContact(String referralContactId) {
    return '$_base/referralcontacts/updatereferralcontact/$referralContactId';
  }

  static String addReferralContact() =>
      '$_base/referralcontacts/addReferralContact';

  static String getAllReferralBookings({
    String? apptFrom,
    String? apptTo,
  }) {
    final params = <String, String>{};
    if (apptFrom != null && apptFrom.isNotEmpty) {
      params['apptFrom'] = apptFrom;
    }
    if (apptTo != null && apptTo.isNotEmpty) {
      params['apptTo'] = apptTo;
    }
    return Uri.parse('$_base/appointment-slots/getallreferralbookings')
        .replace(queryParameters: params.isNotEmpty ? params : null)
        .toString();
  }

  static String updateCustomerPayment(String bookingId) =>
      '$_base/appointment-slots/updatecustomerpayment/$bookingId';

  static String updateDoctorPayment(String bookingId) =>
      '$_base/appointment-slots/updatedoctorpayment/$bookingId';
}
