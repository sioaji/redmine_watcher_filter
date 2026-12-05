# -*- coding: utf-8-unix -*-

module RedmineWatcherFilter
  module WatchersHelperPatch
    JAVASCRIPT_FILE = File.expand_path('../../assets/javascripts/watcher_filter.js', __dir__)

    # Returns the plugin's JavaScript to be embedded in the watcher dialog.
    # Embedding it avoids depending on plugin asset delivery (Propshaft /
    # assets:precompile) and on hooks that are not rendered on every page.
    def watcher_filter_javascript
      File.read(JAVASCRIPT_FILE, :encoding => 'UTF-8').html_safe
    end

    def render_group_select(project)
      list = []
      if project.present?
        list = [[l(:watcher_filter_not_in_any_group), -1]]
        list.concat(project.principals.where(:type => 'Group').sorted.map {|g| [g.name, g.id]})
      end
      select_tag 'user_search_by_group', options_for_select(list), :prompt => l(:watcher_filter_group_select)
    end

    def render_role_select(project)
      list = []
      if project.present?
        list = Role.joins(:members).where(Member.table_name => {:project_id => project.id}).
                 sorted.distinct.map {|r| [r.name, r.id]}
      end
      select_tag 'user_search_by_role', options_for_select(list), :prompt => l(:watcher_filter_role_select)
    end
  end
end
