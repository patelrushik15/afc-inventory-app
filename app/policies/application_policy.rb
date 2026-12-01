class ApplicationPolicy < ActionPolicy::Base
  default_rule nil
  authorize :user, allow_nil: true
end
