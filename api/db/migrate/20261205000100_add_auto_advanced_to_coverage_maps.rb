# frozen_string_literal: true

# Marks a skill the worker promoted to covered without anyone judging the
# evidence, so reports can tell it apart from a judged one.
class AddAutoAdvancedToCoverageMaps < ActiveRecord::Migration[7.0]
  def change
    execute "SET search_path TO ai_interview, public"
    add_column :coverage_maps, :auto_advanced, :boolean, default: false, null: false
  end
end
