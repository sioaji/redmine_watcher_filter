# -*- coding: utf-8-unix -*-

# Redmine 6.x / 7.x (Rails 7.2 / 8.x, Zeitwerk) compatible.
# Files under lib/ are autoloaded by Zeitwerk, so they must define
# RedmineWatcherFilter::* constants and must not be required manually.

Redmine::Plugin.register :redmine_watcher_filter do
  name 'Redmine Watcher Filter plugin'
  author 'ayweak, sioaji'
  description 'Filter issue watchers by group, role and custom field values.'
  version '5.0.0'
  url 'https://github.com/sioaji/redmine_watcher_filter'
  author_url 'https://github.com/ayweak'
  requires_redmine version_or_higher: '6.0.0'
end

# init.rb is executed inside Rails' to_prepare block,
# so patches are re-applied correctly after code reloading.
RedmineWatcherFilter::Hooks

unless WatchersController.ancestors.include?(RedmineWatcherFilter::WatchersControllerPatch)
  WatchersController.prepend RedmineWatcherFilter::WatchersControllerPatch
end

unless WatchersHelper.included_modules.include?(RedmineWatcherFilter::WatchersHelperPatch)
  WatchersHelper.include RedmineWatcherFilter::WatchersHelperPatch
end
