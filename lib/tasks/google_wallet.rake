namespace :wallet do
  desc "Sync the shared Google Wallet EventTicketClass (design, photos, schedule, venues) to all saved passes"
  task sync_class: :environment do
    result = GoogleWalletSync.new.sync_class
    puts "Google Wallet EventTicketClass sync: #{result}"
  end

  desc "Sync the shared class and every responded invitation's saved Google Wallet pass"
  task sync_all: :environment do
    sync = GoogleWalletSync.new
    puts "EventTicketClass: #{sync.sync_class}"

    counts = Hash.new(0)
    Invitation.responded.includes(guests: :table).find_each do |invitation|
      result = sync.sync_invitation(invitation)
      counts[result] += 1
      puts "  Invitation ##{invitation.id} (#{invitation.label}): #{result}"
    end

    puts "Done: #{counts[:updated]} updated, #{counts[:not_saved]} not saved yet."
  end
end
