require_relative '../../../../test_helper'
require 'docs'

class CmakeEntriesFilterTest < Minitest::Spec
  include FilterTestHelper
  self.filter_class = Docs::Cmake::EntriesFilter
  self.filter_type = 'html'

  before do
    @body = <<~HTML
      <dl class="cmake command">
        <dt class="sig sig-object cmake" id="command:find_package_handle_standard_args">
          <code>find_package_handle_standard_args</code>
        </dt>
        <dt class="sig sig-object cmake" id="command:find_package_check_version">
          <code>find_package_check_version</code>
        </dt>
        <dt class="sig sig-object cmake" id="variable:PACKAGE_FOUND">PACKAGE_FOUND</dt>
        <dt class="sig sig-object cmake">Unanchored signature</dt>
        <dt id="version">Version</dt>
      </dl>
    HTML
    context[:base_url] = 'https://cmake.org/cmake/help/latest/'
  end

  it 'indexes each module definition under its own anchor' do
    context[:url] = 'https://cmake.org/cmake/help/latest/module/FindPackageHandleStandardArgs.html'
    result[:path] = 'module/findpackagehandlestandardargs'

    assert_equal [
      ['FindPackageHandleStandardArgs', 'module/findpackagehandlestandardargs'],
      ['find_package_handle_standard_args()', 'module/findpackagehandlestandardargs#command:find_package_handle_standard_args'],
      ['find_package_check_version()', 'module/findpackagehandlestandardargs#command:find_package_check_version'],
      ['PACKAGE_FOUND', 'module/findpackagehandlestandardargs#variable:PACKAGE_FOUND']
    ], filter_result[:entries].map { |entry| [entry.name, entry.path] }
  end

  it 'preserves the existing entry on a standalone command page' do
    context[:url] = 'https://cmake.org/cmake/help/latest/command/find_package.html'
    result[:path] = 'command/find_package'

    assert_equal ['find_package()'], filter_result[:entries].map(&:name)
  end
end
