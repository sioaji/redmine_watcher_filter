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

    # Custom fields of users and groups that the current user can see
    def watcher_filter_custom_fields
      @watcher_filter_custom_fields ||=
        CustomField.where(:type => ['UserCustomField', 'GroupCustomField']).visible.sorted.to_a
    end

    def watcher_filter_custom_field_name(field)
      field.is_a?(GroupCustomField) ? "#{field.name} (#{l(:label_group)})" : field.name
    end

    # Drop-down list to choose the target custom field
    def render_custom_field_select
      list = watcher_filter_custom_fields.map {|f| [watcher_filter_custom_field_name(f), f.id]}
      select_tag 'user_search_by_cf', options_for_select(list),
                 :prompt => l(:watcher_filter_custom_field_select)
    end

    # Drop-down list of the values that active users/groups have,
    # grouped by custom field. Each option value is "<custom_field_id>:<value>".
    def render_custom_field_value_select
      fields = watcher_filter_custom_fields
      values =
        if fields.any?
          CustomValue.
            where(:customized_type => 'Principal', :custom_field_id => fields.map(&:id)).
            where(:customized_id => Principal.active.select(:id)).
            where.not(:value => [nil, '']).
            distinct.
            pluck(:custom_field_id, :value)
        else
          []
        end

      option_groups = fields.filter_map do |field|
        options = values.select {|id, _| id == field.id}.map do |_, value|
          # same as Redmine's display of custom values (e.g. bool => Yes/No)
          label = format_object(field.format.formatted_value(self, field, value, nil, false), :html => false).to_s
          label = value if label.blank?
          [label, "#{field.id}:#{value}"]
        end
        next if options.empty?

        content_tag('optgroup',
                    options_for_select(options.uniq.sort_by(&:first)),
                    :label => watcher_filter_custom_field_name(field),
                    'data-cf-id' => field.id)
      end

      select_tag 'user_search_by_cfv', safe_join(option_groups),
                 :prompt => l(:watcher_filter_custom_field_value)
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
