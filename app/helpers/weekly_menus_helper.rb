module WeeklyMenusHelper
  # "Monday, Dec 7" when the menu's week starts on a Monday; otherwise just the day's name.
  def weekly_menu_day_heading(weekly_menu, day, index)
    day_name = I18n.t("enums.planned_meal.day.#{day}")
    return day_name unless weekly_menu.week_of&.monday?

    I18n.t("weekly_menus.day_heading", day: day_name, date: I18n.l(weekly_menu.week_of + index, format: :month_day))
  end
end
