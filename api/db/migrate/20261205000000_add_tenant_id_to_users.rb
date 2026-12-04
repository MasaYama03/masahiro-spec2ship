# frozen_string_literal: true

# A user belongs to one organisation. Login reads it instead of trusting a
# header sent by the client. No foreign key: organizations lives in the public
# schema owned by another service.
class AddTenantIdToUsers < ActiveRecord::Migration[7.0]
  def up
    execute "SET search_path TO ai_interview, public"

    add_column :users, :tenant_id, :bigint
    add_index  :users, :tenant_id, name: 'idx_ai_interview_users_tenant_id'

    # Existing users had no organisation. They are assigned the first one, the
    # same organisation the old login fell back to.
    execute <<~SQL.squish
      UPDATE users SET tenant_id = (SELECT id FROM public.organizations ORDER BY id LIMIT 1)
      WHERE tenant_id IS NULL
    SQL
  end

  def down
    remove_index  :users, name: 'idx_ai_interview_users_tenant_id'
    remove_column :users, :tenant_id
  end
end
