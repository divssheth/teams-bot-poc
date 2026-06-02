class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  class << self
    def fake_upsert!(conditions, attributes)
      obj = find_or_initialize_by(conditions)
      obj.update!(attributes)
      obj
    end
  end
end
