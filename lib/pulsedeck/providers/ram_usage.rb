# typed: strict
# frozen_string_literal: true

module Pulsedeck
  module Providers
    # Used RAM in GB (MemTotal minus MemAvailable), from /proc/meminfo.
    class RamUsage < Base
      MEMINFO = '/proc/meminfo'
      # Written by systemd-udevd from SMBIOS. Any user can read it. /sys/firmware/dmi needs root.
      DMI_UDEV = '/run/udev/data/+dmi:id'

      sig { override.returns(String) }
      def id = 'ram_usage'

      sig { override.returns(String) }
      def label = 'RAM usage'

      sig { override.returns(String) }
      def unit = 'GB'

      sig { override.returns(T.nilable(Float)) }
      def read
        text = File.read(MEMINFO)
        total = field(text, 'MemTotal')
        available = field(text, 'MemAvailable')
        return nil unless total && available

        (total - available) / (1024.0 * 1024)
      rescue SystemCallError
        nil
      end

      sig { override.returns(T.nilable(Float)) }
      def min = 0.0

      # Installed RAM in GB. MemTotal is smaller, so use it only when the DMI data is not available.
      sig { override.returns(T.nilable(Float)) }
      def max
        installed_bytes = dmi_installed_bytes
        return installed_bytes / (1024.0**3) if installed_bytes

        total = meminfo_total
        total && (total / (1024.0 * 1024))
      end

      private

      # Sum of all memory device sizes in bytes, or nil.
      sig { returns(T.nilable(Integer)) }
      def dmi_installed_bytes
        sizes = File.read(DMI_UDEV).scan(/^E:MEMORY_DEVICE_\d+_SIZE=(\d+)$/).flatten
        sizes.empty? ? nil : sizes.sum { |size| Integer(size, 10) }
      rescue SystemCallError
        nil
      end

      sig { returns(T.nilable(Integer)) }
      def meminfo_total
        field(File.read(MEMINFO), 'MemTotal')
      rescue SystemCallError
        nil
      end

      sig { params(text: String, name: String).returns(T.nilable(Integer)) }
      def field(text, name)
        match = text.match(/^#{name}:\s+(\d+)\s*kB/)
        match && Integer(match[1], 10)
      end
    end
  end
end
