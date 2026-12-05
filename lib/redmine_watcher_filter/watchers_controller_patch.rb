# -*- coding: utf-8-unix -*-

module RedmineWatcherFilter
  module WatchersControllerPatch
    # based on redmine v7.0.4 app/controllers/watchers_controller.rb
    # (WatchersController#users_for_new_watcher), with extra filter conditions.
    def users_for_new_watcher
      scope = nil
      if params[:q].blank?
        if @project.present?
          scope = @project.principals.assignable_watchers
        elsif @projects.present? && @projects.size > 1
          scope = Principal.joins(:members).where(:members => {:project_id => @projects}).assignable_watchers.distinct
        end
      else
        scope = Principal.assignable_watchers.limit(100)
      end
      return [] if scope.nil?

      scope = watcher_filter_add_conditions(scope)

      users = scope.sorted.like(params[:q]).to_a
      if @watchables && @watchables.size == 1
        watchable_object = @watchables.first
        users -= watchable_object.visible_watcher_users
      end
      @watchables&.each do |watchable|
        users.reject! {|user| !watchable.valid_watcher?(user)}
      end
      users
    end

    private

    def watcher_filter_add_conditions(scope)
      principals = Principal.table_name

      # custom field value: "<custom_field_id>:<value>" (exact match)
      if params[:cfv].present?
        cf_id, value = params[:cfv].to_s.split(':', 2)
        customized_ids =
          CustomValue.
            joins(:custom_field).
            merge(CustomField.visible).
            where(:customized_type => 'Principal',
                  :custom_field_id => cf_id.to_i,
                  :value => value.to_s).
            select(:customized_id)
        scope = scope.where(:id => customized_ids)
      end

      # group
      if params[:group_id].present?
        groups_users = "#{ActiveRecord::Base.table_name_prefix}groups_users#{ActiveRecord::Base.table_name_suffix}"
        scope = scope.where(:type => 'User')
        if params[:group_id].to_i > 0
          scope = scope.where("#{principals}.id IN (SELECT user_id FROM #{groups_users} WHERE group_id = ?)",
                              params[:group_id].to_i)
        else
          scope = scope.where("#{principals}.id NOT IN (SELECT user_id FROM #{groups_users})")
        end
      end

      # role
      if params[:role_id].present?
        member_ids = Member.joins(:member_roles).
                       where(MemberRole.table_name => {:role_id => params[:role_id].to_i})
        member_ids = member_ids.where(:project_id => @project.id) if @project.present?
        scope = scope.where(:id => member_ids.select(:user_id))
      end

      scope
    end
  end
end
