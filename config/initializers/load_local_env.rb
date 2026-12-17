# Load local .env file in development/test without requiring extra gems.
if Rails.env.development? || Rails.env.test?
  env_file = Rails.root.join(".env")
  if File.exist?(env_file)
    File.readlines(env_file, chomp: true).each do |line|
      next if line.strip.empty? || line.strip.start_with?("#")
      key, value = line.split("=", 2)
      next if key.blank? || value.nil?
      ENV[key.strip] ||= value.strip.gsub(/\A["']|["']\z/, "")
    end
  end
end
