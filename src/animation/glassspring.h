// SPDX-License-Identifier: MIT
// GlassSpring: a damped harmonic oscillator that follows `target`.
//
// Used for every elastic motion in Jadro.Glass (press deformation, shape morphs, selection
// pills, popover materialization). It ticks on Qt's animation driver (vsync-locked in Qt
// Quick) and stops itself as soon as it settles, so idle UIs schedule no frames.
#pragma once

#include <QAbstractAnimation>
#include <QObject>
#include <QtQml/qqmlregistration.h>

namespace JadroGlass {

class GlassSpring;

class SpringDriver : public QAbstractAnimation
{
public:
    explicit SpringDriver(GlassSpring *spring);
    int duration() const override { return -1; }

protected:
    void updateCurrentTime(int currentTime) override;

private:
    GlassSpring *m_spring;
    int m_last = 0;
};

class GlassSpring : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(qreal target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(qreal value READ value WRITE setValue NOTIFY valueChanged)
    Q_PROPERTY(qreal velocity READ velocity NOTIFY valueChanged)
    Q_PROPERTY(qreal stiffness READ stiffness WRITE setStiffness NOTIFY parametersChanged)
    Q_PROPERTY(qreal damping READ damping WRITE setDamping NOTIFY parametersChanged)
    Q_PROPERTY(qreal mass READ mass WRITE setMass NOTIFY parametersChanged)
    Q_PROPERTY(qreal epsilon READ epsilon WRITE setEpsilon NOTIFY parametersChanged)
    Q_PROPERTY(qreal dampingRatio READ dampingRatio NOTIFY parametersChanged)
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)

public:
    explicit GlassSpring(QObject *parent = nullptr);
    ~GlassSpring() override;

    qreal target() const { return m_target; }
    void setTarget(qreal t);
    qreal value() const { return m_value; }
    void setValue(qreal v);   // moves the current value (keeps velocity); spring resumes
    qreal velocity() const { return m_velocity; }
    qreal stiffness() const { return m_stiffness; }
    void setStiffness(qreal k);
    qreal damping() const { return m_damping; }
    void setDamping(qreal c);
    qreal mass() const { return m_mass; }
    void setMass(qreal m);
    qreal epsilon() const { return m_epsilon; }
    void setEpsilon(qreal e);
    qreal dampingRatio() const;
    bool running() const { return m_running; }
    bool enabled() const { return m_enabled; }
    void setEnabled(bool on);

    Q_INVOKABLE void snap(qreal v);            // jump to v, zero velocity, stop
    Q_INVOKABLE void impulse(qreal velocity);  // add velocity (e.g. a fling)
    // Advance the simulation by dt seconds (deterministic; used by the driver and tests).
    // Returns true while still moving.
    Q_INVOKABLE bool step(qreal dt);
    // When false, the spring is not ticked by Qt's animation driver (tests step manually).
    static void setAutoDrive(bool on);

Q_SIGNALS:
    void targetChanged();
    void valueChanged();
    void parametersChanged();
    void runningChanged();
    void enabledChanged();
    void settled();

private:
    void start();
    void stop();
    bool isSettled() const;

    SpringDriver *m_driver = nullptr;
    qreal m_target = 0;
    qreal m_value = 0;
    qreal m_velocity = 0;
    qreal m_stiffness = 320;
    qreal m_damping = 24;
    qreal m_mass = 1;
    qreal m_epsilon = 0.001;
    bool m_running = false;
    bool m_enabled = true;
    static inline bool s_autoDrive = true;
};

} // namespace JadroGlass
