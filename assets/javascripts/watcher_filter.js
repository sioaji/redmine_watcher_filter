// -*- coding: utf-8-unix -*-

// JavaScript for the watcher dialog.
// This file is embedded inline into watchers/_new.html.erb by
// WatchersHelper#watcher_filter_javascript, so that it works without
// "rake assets:precompile" on Redmine 6+ (Propshaft).
// based on redmine v7.0.4 app/assets/javascripts/application-legacy.js (observeSearchfield)
window.WatcherFilter = {
    init: function(o) {
        var $field = $('#' + o.fieldId);
        if ($field.length === 0) { return; }
        var $form = $field.closest('form');
        var checkedValues = {};

        var saveChecked = function() {
            $form.find(o.checkboxSelector).not('.hidden-checked-value').each(function() {
                if ($(this).prop('checked')) {
                    checkedValues[$(this).val()] = true;
                } else {
                    delete checkedValues[$(this).val()];
                }
            });
        };

        var restoreChecked = function() {
            $form.find(o.checkboxSelector).not('.hidden-checked-value').each(function() {
                if (checkedValues[$(this).val()]) {
                    $(this).prop('checked', true);
                }
            });
            // keep values that are checked but not shown in the current result
            $form.find('input.hidden-checked-value').remove();
            $.each(checkedValues, function(val) {
                if ($form.find(o.checkboxSelector + '[value="' + val + '"]').length === 0) {
                    $form.append(
                        $('<input type="hidden" class="hidden-checked-value">')
                            .attr('name', 'watcher[user_ids][]').val(val)
                    );
                }
            });
        };

        var search = function() {
            saveChecked();
            $.ajax({
                url: o.url,
                type: 'get',
                data: {
                    q: $field.val(),
                    cfv: $('#' + o.cfvFieldId).val(),
                    group_id: $('#' + o.groupFieldId).val(),
                    role_id: $('#' + o.roleFieldId).val()
                },
                success: function(data) { $('#' + o.targetId).html(data); },
                beforeSend: function() { $field.addClass('ajax-loading'); },
                complete: function() {
                    $field.removeClass('ajax-loading');
                    restoreChecked();
                }
            });
        };

        // text field: poll changes like Redmine's observeSearchfield
        $field.each(function() {
            var $this = $(this);
            $this.addClass('autocomplete');
            $this.attr('data-value-was', $this.val());
            var check = function() {
                if (!$.contains(document, $this[0])) {
                    // dialog content was replaced: stop polling
                    clearInterval(timer);
                    timer = null;
                    return;
                }
                var val = $this.val();
                if ($this.attr('data-value-was') != val) {
                    $this.attr('data-value-was', val);
                    search();
                }
            };
            var timer = setInterval(check, 300);
            var reset = function() {
                if (timer) {
                    clearInterval(timer);
                    timer = setInterval(check, 300);
                }
            };
            $this.on('keyup click mousemove', reset);
        });

        // select boxes
        $('#' + o.groupFieldId + ', #' + o.roleFieldId + ', #' + o.cfvFieldId).on('change', search);

        // target custom field: narrow down the value list to the chosen field
        var $cfv = $('#' + o.cfvFieldId);
        var $allValueGroups = $cfv.children('optgroup').clone();
        $('#' + o.cfFieldId).on('change', function() {
            var cfId = $(this).val();
            var current = $cfv.val();
            $cfv.children('optgroup').remove();
            $allValueGroups.filter(function() {
                return !cfId || $(this).attr('data-cf-id') === cfId;
            }).clone().appendTo($cfv);
            $cfv.val(current);
            if ($cfv.val() !== current) {
                // the selected value belongs to another field: clear it
                $cfv.val('');
                search();
            }
        });

        // checkbox state tracking
        $form.on('change', o.checkboxSelector, function() {
            if ($(this).prop('checked')) {
                checkedValues[$(this).val()] = true;
            } else {
                delete checkedValues[$(this).val()];
            }
            restoreChecked();
        });

        // "Add and continue": reset selection and refresh the candidate list
        $form.on('ajax:success', function(e) {
            if (e.target !== $form[0]) { return; }
            checkedValues = {};
            $form.find('input.hidden-checked-value').remove();
            var $dialog = $form.closest('.ui-dialog-content');
            if ($dialog.length && $dialog.dialog('isOpen')) {
                search();
            }
        });
    }
};
