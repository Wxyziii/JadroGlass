// SPDX-License-Identifier: MIT
#include "glassspring.h"

#include "rendering/glassengine.h"

#include <algorithm>
#include <cmath>

namespace JadroGlass {

SpringDriver::SpringDriver(GlassSpring *spring)
    : QAbstractAnimation(spring)
    , m_spring(spring)
{
}

void SpringDriver::updateCurrentTime(int currentTime)
{
    if (currentTime < m_last)
        m_last = 0;
    // Clamp long gaps (debugger, window hidden) so the spring never explodes.
    const qreal dt = std::min(currentTime - m_last, 64) / 1000.0;
    m_last = currentTime;
    if (dt <= 0)
        return;
    if (!m_spring->step(dt)) {
        m_last = 0;
        stop();
    }
}

GlassSpring::GlassSpring(QObject *parent)
    : QObject(parent)
    , m_driver(new SpringDriver(this))
{
}

GlassSpring::~GlassSpring() = default;

void GlassSpring::setAutoDrive(bool on)
{
    s_autoDrive = on;
}

void GlassSpring::setTarget(qreal t)
{
    if (!std::isfinite(t) || t == m_target)
        return;
    m_target = t;
    Q_EMIT targetChanged();
    auto *engine = GlassEngine::instance();
    if (!m_enabled || engine->reduceMotion() || engine->windowHidden()) {
        snap(t);
        return;
    }
    start();
}

void GlassSpring::setValue(qreal v)
{
    if (!std::isfinite(v) || v == m_value)
        return;
    m_value = v;
    Q_EMIT valueChanged();
    if (m_enabled)
        start();
}

void GlassSpring::setStiffness(qreal k)
{
    k = std::clamp<qreal>(k, 1, 10000);
    if (k == m_stiffness)
        return;
    m_stiffness = k;
    Q_EMIT parametersChanged();
}

void GlassSpring::setDamping(qreal c)
{
    c = std::clamp<qreal>(c, 0, 1000);
    if (c == m_damping)
        return;
    m_damping = c;
    Q_EMIT parametersChanged();
}

void GlassSpring::setMass(qreal m)
{
    m = std::clamp<qreal>(m, 0.01, 100);
    if (m == m_mass)
        return;
    m_mass = m;
    Q_EMIT parametersChanged();
}

void GlassSpring::setEpsilon(qreal e)
{
    e = std::clamp<qreal>(e, 1e-6, 10);
    if (e == m_epsilon)
        return;
    m_epsilon = e;
    Q_EMIT parametersChanged();
}

qreal GlassSpring::dampingRatio() const
{
    return m_damping / (2.0 * std::sqrt(m_stiffness * m_mass));
}

void GlassSpring::setEnabled(bool on)
{
    if (on == m_enabled)
        return;
    m_enabled = on;
    if (!on)
        snap(m_target);
    Q_EMIT enabledChanged();
}

void GlassSpring::snap(qreal v)
{
    stop();
    const bool changed = v != m_value || m_velocity != 0;
    m_value = v;
    m_velocity = 0;
    if (v != m_target) {
        m_target = v;
        Q_EMIT targetChanged();
    }
    if (changed)
        Q_EMIT valueChanged();
}

void GlassSpring::impulse(qreal velocity)
{
    if (!std::isfinite(velocity))
        return;
    m_velocity += velocity;
    start();
}

bool GlassSpring::isSettled() const
{
    // Settled when both displacement and velocity are negligible relative to epsilon.
    return std::abs(m_value - m_target) < m_epsilon && std::abs(m_velocity) < m_epsilon * 10;
}

bool GlassSpring::step(qreal dt)
{
    if (dt <= 0)
        return !isSettled();
    // Semi-implicit Euler with fixed sub-steps: stable for stiff springs at 30-240 Hz.
    constexpr qreal kMaxSub = 1.0 / 480.0;
    const int n = std::max(1, int(std::ceil(dt / kMaxSub)));
    const qreal h = dt / n;
    for (int i = 0; i < n; ++i) {
        const qreal force = -m_stiffness * (m_value - m_target) - m_damping * m_velocity;
        m_velocity += force / m_mass * h;
        m_value += m_velocity * h;
    }
    if (isSettled()) {
        m_value = m_target;
        m_velocity = 0;
        Q_EMIT valueChanged();
        stop();
        Q_EMIT settled();
        return false;
    }
    Q_EMIT valueChanged();
    return true;
}

void GlassSpring::start()
{
    if (isSettled()) {
        if (m_value != m_target) {
            m_value = m_target;
            Q_EMIT valueChanged();
        }
        return;
    }
    if (!m_running) {
        m_running = true;
        Q_EMIT runningChanged();
    }
    if (s_autoDrive && m_driver->state() != QAbstractAnimation::Running)
        m_driver->start();
}

void GlassSpring::stop()
{
    if (m_driver->state() == QAbstractAnimation::Running)
        m_driver->stop();
    if (m_running) {
        m_running = false;
        Q_EMIT runningChanged();
    }
}

} // namespace JadroGlass
