class ApplicationRecord < ActiveRecord::Base
  # Share database behaviour through this base class without creating a table for it.
  primary_abstract_class
end
