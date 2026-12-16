# "/" has no page of its own. It sends each person to their role's main screen, the first page in their menu.
class HomeController < ApplicationController
  def show
    _label, path, = helpers.menu_pages.first
    redirect_to path
  end
end
