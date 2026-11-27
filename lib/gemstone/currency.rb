module Lich
  module Gemstone
    module Currency
      # Silver carried, as Infomon last saw it. Infomon updates it whenever a
      # WEALTH or INFO response goes by, so the value is only as fresh as the
      # last of those; pass +refresh: true+ to send WEALTH QUIET first.
      #
      # @param refresh [Boolean]
      # @return [Integer, nil]
      def self.silver(refresh: false)
        self.refresh if refresh
        Lich::Gemstone::Infomon.get('currency.silver')
      end

      # Send WEALTH so Infomon re-reads the silver carried (WEALTH is quiet by
      # default; LOUD is the option that echoes to the room). The response is
      # parsed on the game thread before hooks run, so hiding it from the front
      # end does not hide it from Infomon.
      #
      # @param all [Boolean] WEALTH ALL, which also refreshes gigas fragments,
      #   redsteel marks and gemstone dust
      # @return [Integer, nil] the refreshed silver
      def self.refresh(all: false)
        Lich::Util.issue_command(all ? 'wealth all' : 'wealth', Lich::Gemstone::Infomon::Parser::Pattern::WealthSilver, silent: true, quiet: true)
        Lich::Gemstone::Infomon.get('currency.silver')
      end

      # Silver stored in worn containers, as WEALTH last reported it.
      #
      # @return [Integer, nil]
      def self.silver_container
        Lich::Gemstone::Infomon.get('currency.silver_container')
      end

      # Carried plus container silver, the "carrying a total of" line.
      #
      # @param refresh [Boolean]
      # @return [Integer, nil]
      def self.silver_total(refresh: false)
        self.refresh if refresh
        Lich::Gemstone::Infomon.get('currency.silver_total')
      end

      # Total value of accessible bank notes, from WEALTH NOTES.
      #
      # @param refresh [Boolean]
      # @return [Integer, nil]
      def self.notes(refresh: false)
        refresh_notes if refresh
        Lich::Gemstone::Infomon.get('currency.notes')
      end

      # Send WEALTH NOTES so Infomon re-reads the note total.
      #
      # @return [Integer, nil]
      def self.refresh_notes
        Lich::Util.issue_command('wealth notes', /^Listing accessible bank notes/, /^Total note value:/, silent: true, quiet: true)
        Lich::Gemstone::Infomon.get('currency.notes')
      end

      def self.redsteel_marks
        Lich::Gemstone::Infomon.get('currency.redsteel_marks')
      end

      def self.tickets
        Lich::Gemstone::Infomon.get('currency.tickets')
      end

      def self.blackscrip
        Lich::Gemstone::Infomon.get('currency.blackscrip')
      end

      def self.bloodscrip
        Lich::Gemstone::Infomon.get('currency.bloodscrip')
      end

      def self.ethereal_scrip
        Lich::Gemstone::Infomon.get('currency.ethereal_scrip')
      end

      def self.raikhen
        Lich::Gemstone::Infomon.get('currency.raikhen')
      end

      def self.elans
        Lich::Gemstone::Infomon.get('currency.elans')
      end

      def self.soul_shards
        Lich::Gemstone::Infomon.get('currency.soul_shards')
      end

      def self.aevit
        Lich::Gemstone::Infomon.get('currency.aevit')
      end

      def self.gold
        Lich::Gemstone::Infomon.get('currency.gold')
      end

      def self.gigas_artifact_fragments
        Lich::Gemstone::Infomon.get('currency.gigas_artifact_fragments')
      end

      def self.gemstone_dust
        Lich::Gemstone::Infomon.get('currency.gemstone_dust')
      end

      # --- Notes inventory and banking helpers (work in progress) ---

      # Class variable to track notes in inventory
      @notes_inventory = []
      @note_names = ['Northwatch bond note', 'Icemule promissory note', 'Borthuum Mining Company scrip', "Wehnimer's promissory note", 'Torren promissory note', 'mining chit', 'City-States promissory note', 'Vornavis promissory note', 'Mist Harbor promissory note', 'salt-stained kraken chit']

      # Represents a banknote with its details.
      class Note
        # @return [Integer] the unique identifier of the note
        attr_accessor :id

        # @return [String] the name or denomination of the note
        attr_accessor :name

        # @return [String] the city where the note is valid
        attr_accessor :city

        # @return [Integer] the monetary value of the note
        attr_accessor :value

        # Initializes a Note.
        #
        # @param id [Integer] the unique identifier of the note
        # @param name [String] the name or denomination of the note
        # @param city [String] the city where the note is valid
        # @param value [Integer] the monetary value of the note
        def initialize(id, name, city, value)
          @id = id
          @name = name
          @city = city
          @value = value
        end
      end

      # Gets all notes currently in inventory.
      #
      # @return [Array<Note>] array of Note objects in inventory
      def self.notes_inventory
        @notes_inventory
      end

      # Adds a note to the inventory.
      #
      # @param note [Note] the note to add to inventory
      # @return [Array<Note>] the updated inventory
      def self.add_note_to_inventory(note)
        @notes_inventory << note
      end

      # Removes a note from the inventory by ID.
      #
      # @param note_id [Integer] the ID of the note to remove
      # @return [Note, nil] the removed note, or nil if not found
      def self.remove_note_from_inventory(note_id)
        @notes_inventory.delete_if { |note| note.id == note_id }
      end

      # Clears all notes from the inventory.
      #
      # @return [void]
      def self.clear_notes_inventory
        @notes_inventory.clear
      end

      # Gets the total value of all notes in inventory.
      #
      # @return [Integer] the sum of all note values
      def self.notes_inventory_value
        @notes_inventory.sum(&:value)
      end

      # Gets all notes from a specific city.
      #
      # @param city [String] the city to filter notes by
      # @return [Array<Note>] array of notes from the specified city
      def self.notes_by_city(city)
        @notes_inventory.select { |note| note.city == city }
      end

      # Finds a note by its ID.
      #
      # @param note_id [Integer] the ID of the note to find
      # @return [Note, nil] the note if found, nil otherwise
      def self.find_note_by_id(note_id)
        @notes_inventory.find { |note| note.id == note_id }
      end

      # Synchronizes the notes inventory with items in GameObj.inv.
      # Adds new notes found in inventory and removes notes no longer present.
      #
      # @return [void]
      def self.sync_notes_from_inventory
        # TODO: GameObj items are never Note objects. Match by noun instead, as
        # Bank does with Bank::NOTE_NOUN (and Bank.notes_in(container) for one
        # container), then build Note objects using Bank.note_value and the
        # @note_names town table.
        inv_notes = GameObj.inv.select { |item| item.is_a?(Note) }
        inv_note_ids = inv_notes.map(&:id)

        # Remove notes from our inventory that are no longer in GameObj.inv
        @notes_inventory.delete_if { |note| !inv_note_ids.include?(note.id) }

        # Add new notes from GameObj.inv that we don't already have
        inv_notes.each do |note|
          @notes_inventory << note unless find_note_by_id(note.id)
        end
      end

      # Gets the total amount of money available.
      #
      # @return [Integer] the total amount of money
      def self.total_money
        # TODO: Combine Currency.silver_total (carried + containers),
        # Currency.notes (WEALTH NOTES total) and Bank.account[:total].
      end

      # Gets information about notes in possession.
      #
      # @return [Array<Note>] list of Note objects
      def self.get_notes
        # TODO: Implement get notes logic (all containers, not only the STOW
        # default that Bank.notes_in uses)
      end

      # Gets information about notes in a specific town.
      #
      # @param town [String] the name of the town
      # @return [Array<Note>] list of Note objects for the town
      def self.get_notes_for_town(town)
        # TODO: Implement get notes for town logic
      end

      # Gets a note that can be used for transactions.
      #
      # @return [Note] a Note object to use
      def self.get_note_to_use
        # TODO: Implement get note to use logic; Bank.local_bank can tell which
        # town the character is standing in.
      end

=begin
  Note-aware helpers layered on Lich::Gemstone::Bank and Currency.

  Covered upstream (use these, do not reimplement):
    go get x silvers         -> Bank.withdraw(x)
    go get x note            -> Bank.withdraw(x, note: true)
    go deposit silvers       -> Bank.deposit(x) / Bank.deposit
    go deposit a note        -> Bank.deposit_note
    silver carried / total   -> Currency.silver, Currency.silver_total
    note total               -> Currency.notes

  Still to build here:
    how much money do I have (total_money),
    what note(s) do I have (get_notes),
    what note(s) do I have for this town (get_notes_for_town),
    get my note to use (get_note_to_use),
    expand options from here
=end
    end
  end
end
