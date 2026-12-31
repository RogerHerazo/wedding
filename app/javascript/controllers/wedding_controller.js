import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "countdown",
    "days",
    "hours",
    "minutes",
    "seconds",
    "rsvpToggle",
    "rsvpDrawer",
    "rsvpForm",
    "rsvpStatus",
    "rsvpSubmit",
    "rsvpWhatsappFallback",
    "rsvpWalletBox",
    "rsvpWalletLink"
  ]

  static values = {
    errorMessage: String,
    whatsappEnabled: { type: Boolean, default: false }
  }

  connect() {
    this.reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches

    // 1. Trigger load choreography
    this.loadFrame = requestAnimationFrame(() => {
      document.body.classList.add("loaded")
    })

    // 2. Live Countdown to July 3, 2027 15:30 COT (UTC-5)
    const iso = this.hasCountdownTarget ? this.countdownTarget.dataset.targetIso : "2027-07-03T15:30:00-05:00"
    this.targetTimestamp = Date.parse(iso)
    this.renderCountdown(false)
    this.countdownTimer = setInterval(() => this.renderCountdown(true), 1000)

    // 3. Scroll Reveals (IntersectionObserver)
    this.setupRevealObserver()

    // 4. Subtle Parallax on Photographs (if present)
    this.setupParallax()
  }

  disconnect() {
    if (this.loadFrame) cancelAnimationFrame(this.loadFrame)
    if (this.countdownTimer) clearInterval(this.countdownTimer)
    if (this.tickTimeout) clearTimeout(this.tickTimeout)
    if (this.observer) this.observer.disconnect()
    if (this.onScroll) window.removeEventListener("scroll", this.onScroll)
  }

  renderCountdown(animate) {
    const remainingSeconds = Math.max(0, Math.floor((this.targetTimestamp - Date.now()) / 1000))
    const d = Math.floor(remainingSeconds / 86400)
    const h = Math.floor((remainingSeconds % 86400) / 3600)
    const m = Math.floor((remainingSeconds % 3600) / 60)
    const s = remainingSeconds % 60

    const update = () => {
      if (this.hasDaysTarget) this.daysTarget.textContent = this.pad(d)
      if (this.hasHoursTarget) this.hoursTarget.textContent = this.pad(h)
      if (this.hasMinutesTarget) this.minutesTarget.textContent = this.pad(m)
      if (this.hasSecondsTarget) this.secondsTarget.textContent = this.pad(s)
    }

    if (animate && !this.reducedMotion && this.hasSecondsTarget) {
      this.secondsTarget.classList.add("tick")
      this.tickTimeout = setTimeout(() => {
        update()
        this.secondsTarget.classList.remove("tick")
      }, 120)
    } else if (this.hasSecondsTarget) {
      update()
    }
  }

  pad(n) {
    return n < 10 ? `0${n}` : String(n)
  }

  setupRevealObserver() {
    const revealTargets = this.element.querySelectorAll(
      ".milestone-card, .day-block, .palette-strip, #rsvp-word, #rsvp-signature"
    )

    const revealElement = (el) => {
      if (el.classList.contains("milestone-card")) {
        const frame = el.querySelector(".milestone-reveal")
        if (frame) {
          const delay = frame.getAttribute("data-reveal-delay") || 0
          if (delay) frame.style.transitionDelay = `${delay}ms`
          frame.classList.add("in-view")
        }
      } else if (el.classList.contains("palette-strip")) {
        el.querySelectorAll(".swatch").forEach((swatch) => {
          const delay = swatch.getAttribute("data-swatch-delay") || 0
          if (delay) swatch.style.transitionDelay = `${delay}ms`
          swatch.classList.add("in-view")
        })
      } else {
        const delay = el.getAttribute("data-reveal-delay") || 0
        if (delay) el.style.transitionDelay = `${delay}ms`
      }
      el.classList.add("in-view")
    }

    if ("IntersectionObserver" in window) {
      this.observer = new IntersectionObserver((entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            revealElement(entry.target)
            this.observer.unobserve(entry.target)
          }
        })
      }, { threshold: 0.05 })

      revealTargets.forEach((el) => this.observer.observe(el))
    } else {
      revealTargets.forEach(revealElement)
    }
  }

  setupParallax() {
    if (this.reducedMotion) return

    const parallaxImgs = this.element.querySelectorAll(".parallax-img")
    if (parallaxImgs.length === 0) return

    let ticking = false

    const updateParallax = () => {
      const vh = window.innerHeight
      parallaxImgs.forEach((img) => {
        const rect = img.parentElement.getBoundingClientRect()
        if (rect.bottom > 0 && rect.top < vh) {
          const progress = (rect.top + rect.height / 2 - vh / 2) / vh
          const offset = progress * 24
          img.style.transform = `translate3d(0,${offset.toFixed(1)}px,0)`
        }
      })
      ticking = false
    }

    this.onScroll = () => {
      if (!ticking) {
        requestAnimationFrame(updateParallax)
        ticking = true
      }
    }

    window.addEventListener("scroll", this.onScroll, { passive: true })
  }

  toggleMap(event) {
    const btn = event.currentTarget
    const targetId = btn.dataset.mapTargetId
    const card = targetId ? document.getElementById(targetId) : null
    if (!card) return

    const isExpanded = btn.getAttribute("aria-expanded") === "true"
    btn.setAttribute("aria-expanded", String(!isExpanded))
    card.classList.toggle("is-collapsed", isExpanded)
  }

  toggleRsvp() {
    if (!this.hasRsvpDrawerTarget || !this.hasRsvpToggleTarget) return

    const isOpen = this.rsvpDrawerTarget.classList.toggle("open")
    this.rsvpToggleTarget.setAttribute("aria-expanded", String(isOpen))
  }

  async submitRsvp(event) {
    event.preventDefault()
    if (!this.hasRsvpFormTarget || !this.hasRsvpStatusTarget) return

    const form = this.rsvpFormTarget
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content
    if (this.hasRsvpSubmitTarget) this.rsvpSubmitTarget.disabled = true
    if (this.hasRsvpWhatsappFallbackTarget) this.rsvpWhatsappFallbackTarget.hidden = true

    // Open synchronously on user submit only when WhatsApp flow is enabled
    const waWindow = this.whatsappEnabledValue ? window.open("", "_blank") : null

    try {
      const response = await fetch(form.action, {
        method: "POST",
        headers: {
          "Accept": "application/json",
          ...(csrfToken ? { "X-CSRF-Token": csrfToken } : {})
        },
        body: new FormData(form)
      })

      const data = await response.json()
      if (response.ok) {
        this.rsvpStatusTarget.textContent = data.message

        if (this.hasRsvpWalletBoxTarget) {
          if (data.wallet_url) {
            if (this.hasRsvpWalletLinkTarget) this.rsvpWalletLinkTarget.href = data.wallet_url
            this.rsvpWalletBoxTarget.hidden = false
          } else {
            this.rsvpWalletBoxTarget.hidden = true
          }
        }

        if (data.whatsapp_url) {
          if (waWindow && !waWindow.closed) {
            waWindow.opener = null
            waWindow.location.href = data.whatsapp_url
          } else if (this.hasRsvpWhatsappFallbackTarget) {
            this.rsvpWhatsappFallbackTarget.href = data.whatsapp_url
            this.rsvpWhatsappFallbackTarget.hidden = false
          }
        } else if (waWindow && !waWindow.closed) {
          waWindow.close()
        }
      } else {
        if (waWindow && !waWindow.closed) waWindow.close()
        this.rsvpStatusTarget.textContent = (data.errors || [this.errorMessageValue]).join(", ")
      }
    } catch (_error) {
      if (waWindow && !waWindow.closed) waWindow.close()
      this.rsvpStatusTarget.textContent = this.errorMessageValue
    } finally {
      if (this.hasRsvpSubmitTarget) this.rsvpSubmitTarget.disabled = false
    }
  }
}
