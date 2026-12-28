module Docs
  class Vagrant
    class EntriesFilter < Docs::Terraform::EntriesFilter
      def get_type
        type = super.delete_prefix('Documentation: ')
        type == 'Terraform' ? 'Vagrant' : type
      end
    end
  end
end
