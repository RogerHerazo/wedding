require "test_helper"

class WeddingControllerTest < ActionDispatch::IntegrationTest
  test "renders wedding landing page in Spanish by default without public RSVP form" do
    get root_url
    assert_response :success
    assert_select "html[lang='es']"
    assert_select "h1.page-title", "Rossimari y Roger"
    assert_select "a#btn-es.active", "ES"
    assert_select "a#btn-en", "EN"
    assert_select ".countdown-grid[data-target-iso='2027-07-03T15:30:00-05:00']"
    assert_select "form#rsvp-form", count: 0
    assert_select "#rsvp-invite-only"
    assert_select "section#our-story h2", "Nuestra historia"
    assert_select "section#wedding-weekend article.day-block", count: 5
    assert_select "section#wedding-weekend iframe", count: 2
    assert_select "a[href='https://maps.app.goo.gl/p49JYpc8MsFBraPx7']", minimum: 1
    assert_select "section#attire"
    assert_select "section#travel"
    assert_select "section#travel iframe", count: 3
    assert_select "section#rsvp"
    assert_select "section#registry"
    assert_select "a[href*='support']", count: 0
    assert_select "meta[name='robots'][content='index, follow']"
    assert_select "meta[property='og:image'][content='https://rossiyroger.com/og-share.jpg']"
    assert_select "meta[property='og:locale'][content='es_CO']"
    assert_select "meta[name='twitter:card'][content='summary_large_image']"
    assert_select "link[rel='canonical'][href='https://rossiyroger.com/']"
    assert_select "link[rel='alternate'][hreflang='en'][href='https://rossiyroger.com/en']"
    assert_select "link[rel='icon'][href='/icon.svg?v=2']"
    assert_select "link[rel='apple-touch-icon'][href='/apple-touch-icon.png?v=2']"
  end

  test "renders wedding landing page in English on /en" do
    get root_url(locale: :en)
    assert_response :success
    assert_select "html[lang='en']"
    assert_select "h1.page-title", "Rossimari and Roger"
    assert_select "a#btn-en.active", "EN"
    assert_select "section#our-story h2", "Our story"
    assert_select "section#wedding-weekend h2", "Wedding Weekend"
    assert_select "section#registry h2", "Gifts & Registry"
    assert_select "#rsvp-invite-only"
    assert_select "a[href*='support']", count: 0
    assert_select "meta[property='og:locale'][content='en_US']"
    assert_select "link[rel='canonical'][href='https://rossiyroger.com/en']"
  end

  test "renders unlinked support page in Spanish by default with support email only" do
    get support_url
    assert_response :success
    assert_select "html[lang='es']"
    assert_select "h1#support-heading", "Soporte"
    assert_select "a[href='mailto:support@rossiyroger.com']", "support@rossiyroger.com"
    assert_select "meta[name='robots'][content='noindex, nofollow']"
    assert_select "meta[property='og:image']", count: 0
    assert_no_match(/\+57|301|304|Ahumada|Herazo|gmail\.com/i, response.body)
  end

  test "renders unlinked support page in English on /en/support" do
    get support_url(locale: :en)
    assert_response :success
    assert_select "html[lang='en']"
    assert_select "h1#support-heading", "Support"
    assert_select "a[href='mailto:support@rossiyroger.com']", "support@rossiyroger.com"
    assert_select "meta[name='robots'][content='noindex, nofollow']"
    assert_select "meta[property='og:image']", count: 0
    assert_no_match(/\+57|301|304|Ahumada|Herazo|gmail\.com/i, response.body)
  end
end
