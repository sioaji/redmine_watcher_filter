# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class RedmineWatcherFilter::WatchersControllerTest < Redmine::ControllerTest
  tests WatchersController

  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles,
           :groups_users, :issues, :trackers, :projects_trackers, :issue_statuses,
           :enabled_modules, :enumerations, :watchers,
           :custom_fields, :custom_values

  def setup
    @request.session[:user_id] = 1 # admin
  end

  def candidate_ids(params)
    get :autocomplete_for_user, :params => {:project_id => 'ecookbook'}.merge(params), :xhr => true
    assert_response :success
    css_select('input[name="watcher[user_ids][]"]').map {|i| i['value'].to_i}.sort
  end

  def test_new_dialog_should_contain_filter_controls_and_inline_script
    get :new, :params => {:object_type => 'issue', :object_id => '2'}, :format => 'js', :xhr => true
    assert_response :success
    assert_include 'user_search_by_cfv', response.body
    assert_include 'user_search_by_group', response.body
    assert_include 'user_search_by_role', response.body
    assert_include 'user_search_by_cf', response.body
    assert_include 'window.WatcherFilter', response.body
    assert_include 'WatcherFilter.init', response.body
    # the search URL in the inline script must not be HTML-escaped (&amp;)
    assert_not_include 'amp;', response.body[/WatcherFilter\.init.*/m]
    assert_include 'project_id=ecookbook', response.body
  end

  def test_without_filter_should_list_project_principals
    ids = candidate_ids({})
    assert_equal Project.find(1).principals.assignable_watchers.pluck(:id).sort, ids
  end

  def test_filter_by_name
    ids = candidate_ids(:q => 'jsmith')
    assert_equal [2], ids
  end

  def test_filter_by_role
    all_ids = candidate_ids({})
    expected = Member.joins(:member_roles).
                 where(:project_id => 1, :member_roles => {:role_id => 2}).
                 pluck(:user_id).uniq.sort & all_ids
    ids = candidate_ids(:role_id => '2')
    assert_equal expected, ids
    assert ids.size < all_ids.size
  end

  def test_filter_by_group
    project = Project.find(1)
    group = Group.find(10)
    Member.create!(:project => project, :principal => group, :role_ids => [2])

    ids = candidate_ids(:group_id => group.id.to_s)
    assert_equal group.users.pluck(:id).sort, ids
    assert_include 8, ids
  end

  def test_filter_not_in_any_group
    Member.create!(:project => Project.find(1), :principal => Group.find(10), :role_ids => [2])
    all_ids = candidate_ids({})
    assert_include 8, all_ids

    ids = candidate_ids(:group_id => '-1')
    assert_not_include 8, ids
    assert_not_include 10, ids
    assert ids.any?
  end

  def test_new_dialog_should_list_custom_field_values
    get :new, :params => {:object_type => 'issue', :object_id => '2'}, :format => 'js', :xhr => true
    assert_response :success
    # values are listed per custom field as "<custom_field_id>:<value>"
    assert_match /data-cf-id=\\?"4\\?"/, response.body
    assert_include '4:01 42 50 00 00', response.body
    assert_include '4:01 23 45 67 89', response.body
  end

  def test_filter_by_custom_field_value
    assert_equal [2], candidate_ids(:cfv => '4:01 42 50 00 00')
  end

  def test_filter_by_custom_field_value_should_be_exact_match
    assert_equal [], candidate_ids(:cfv => '4:42 50')
  end

  def test_filter_by_custom_field_value_of_other_field
    other = UserCustomField.where.not(:id => 4).first
    assert_equal [], candidate_ids(:cfv => "#{other.id}:01 42 50 00 00")
  end

  def test_filters_should_be_combined
    ids = candidate_ids(:role_id => '1', :q => 'dlopper')
    assert_equal [], ids
  end
end
