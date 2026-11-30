# The public request-access form: the sign-in lookup's address check plus an optional note.
class AccessRequestForm < EmailLookup
  NOTE_MAX_LENGTH = 500

  attribute :note, :string

  validates :note, length: { maximum: NOTE_MAX_LENGTH, message: ->(_object, _data) { I18n.t("access_requests.create.note_too_long") } }
end
