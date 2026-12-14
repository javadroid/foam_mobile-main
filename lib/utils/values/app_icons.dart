part of '../values.dart';

/// Semantic icon set for the Foam design system.
///
/// Screens should reference these names instead of raw [Icons] so the glyph
/// family stays consistent and can be swapped in one place later.
abstract final class AppIcons {
  // Navigation
  static const IconData back = Icons.arrow_back_ios_new_rounded;
  static const IconData forward = Icons.arrow_forward_ios_rounded;
  static const IconData refresh = Icons.refresh_rounded;
  static const IconData close = Icons.close_rounded;

  // Provider / profile
  static const IconData verified = Icons.verified_rounded;
  static const IconData cleaningService = Icons.cleaning_services_rounded;
  static const IconData vendor = Icons.storefront_rounded;
  static const IconData rider = Icons.two_wheeler_rounded;
  static const IconData person = Icons.person_outline_rounded;

  // Meta
  static const IconData schedule = Icons.schedule_rounded;
  static const IconData calendar = Icons.calendar_today_rounded;
  static const IconData clock = Icons.access_time_rounded;
  static const IconData location = Icons.location_on_outlined;
  static const IconData myLocation = Icons.my_location_rounded;

  // Status
  static const IconData quote = Icons.request_quote_outlined;
  static const IconData accepted = Icons.check_circle_outline_rounded;
  static const IconData declined = Icons.cancel_outlined;
  static const IconData pending = Icons.hourglass_empty_rounded;
  static const IconData info = Icons.info_outline_rounded;
  static const IconData completed = Icons.check_circle_rounded;
  static const IconData check = Icons.check_rounded;
  static const IconData waiting = Icons.hourglass_bottom_rounded;
  static const IconData report = Icons.report_problem_outlined;
  static const IconData inactive = Icons.radio_button_unchecked_rounded;
  static const IconData escrow = Icons.lock_clock_outlined;
  static const IconData moneyIn = Icons.arrow_downward_rounded;
  static const IconData moneyOut = Icons.arrow_upward_rounded;

  // Actions
  static const IconData send = Icons.send_rounded;
  static const IconData notifications = Icons.notifications_none_rounded;
  static const IconData play = Icons.play_arrow_rounded;
  static const IconData finish = Icons.task_alt_rounded;
  static const IconData logout = Icons.logout_rounded;

  // Forms
  static const IconData add = Icons.add_rounded;
  static const IconData edit = Icons.edit_outlined;
  static const IconData delete = Icons.delete_outline_rounded;
  static const IconData search = Icons.search_rounded;
  static const IconData expandMore = Icons.expand_more_rounded;
  static const IconData chevronRight = Icons.chevron_right_rounded;
  static const IconData filter = Icons.tune_rounded;
  static const IconData visibility = Icons.visibility_outlined;
  static const IconData visibilityOff = Icons.visibility_off_outlined;
  static const IconData error = Icons.error_outline_rounded;
  static const IconData addLocation = Icons.add_location_alt_outlined;
  static const IconData bookmark = Icons.bookmark_outline_rounded;

  // Payments
  static const IconData secure = Icons.lock_outline_rounded;
  static const IconData card = Icons.credit_card_rounded;
  static const IconData mobilePay = Icons.phone_iphone_rounded;

  // Rating
  static const IconData star = Icons.star_rounded;
  static const IconData starOutline = Icons.star_outline_rounded;

  // Tabs
  static const IconData home = Icons.home_outlined;
  static const IconData homeActive = Icons.home_rounded;
  static const IconData history = Icons.history_outlined;
  static const IconData historyActive = Icons.history_rounded;
  static const IconData basket = Icons.shopping_bag_outlined;
  static const IconData basketActive = Icons.shopping_bag_rounded;
  static const IconData orders = Icons.receipt_long_outlined;
  static const IconData ordersActive = Icons.receipt_long;
  static const IconData stores = Icons.storefront_outlined;
  static const IconData storesActive = Icons.storefront_rounded;
  static const IconData revenue = Icons.trending_up_rounded;
  static const IconData dashboard = Icons.dashboard_outlined;
  static const IconData dashboardActive = Icons.dashboard_rounded;
  static const IconData requests = Icons.inbox_outlined;
  static const IconData requestsActive = Icons.inbox_rounded;
  static const IconData jobs = Icons.work_outline_rounded;
  static const IconData jobsActive = Icons.work_rounded;
  static const IconData wallet = Icons.account_balance_wallet_outlined;
  static const IconData walletActive = Icons.account_balance_wallet_rounded;
  static const IconData profile = Icons.person_outline_rounded;
  static const IconData profileActive = Icons.person_rounded;

  // Empty states
  static const IconData emptyRequests = Icons.mark_email_read_outlined;
  static const IconData emptyJobs = Icons.assignment_outlined;

  // Misc
  static const IconData switchApp = Icons.shopping_bag_outlined;
}
