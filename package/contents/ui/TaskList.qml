/*
    SPDX-FileCopyrightText: 2012-2013 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "code/LayoutMetrics.js" as LayoutMetrics

GridLayout {
    property bool animating: false

    rowSpacing: 0
    columnSpacing: 0

    property int animationsRunning: 0
    onAnimationsRunningChanged: {
        animating = animationsRunning > 0;
    }

    required property int count

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    // Minimum mode: if all natural icon+title widths exceed the available task
    // bar width, cap only the longest titles at a common width (water-filling),
    // so short titles stay fully visible and long titles elide with "…" at the end.
    readonly property real minimumCap: {
        if (!tasks.minimumMode || vertical || !Plasmoid.configuration.fill || tasks.width <= 0) {
            return Infinity;
        }

        const widths = [];
        for (let i = 0; i < children.length; ++i) {
            const item = children[i];
            if (item && item.contentWidth !== undefined) {
                widths.push(item.contentWidth);
            }
        }
        if (widths.length === 0) {
            return Infinity;
        }

        const budget = tasks.width * Math.max(1, rows);
        let total = 0;
        let largest = 0;
        for (let i = 0; i < widths.length; ++i) {
            total += widths[i];
            if (widths[i] > largest) {
                largest = widths[i];
            }
        }
        if (total <= budget) {
            return Infinity;
        }

        let low = 0;
        let high = largest;
        for (let iteration = 0; iteration < 40; ++iteration) {
            const mid = (low + high) / 2;
            let sum = 0;
            for (let i = 0; i < widths.length; ++i) {
                sum += Math.min(widths[i], mid);
            }
            if (sum > budget) {
                high = mid;
            } else {
                low = mid;
            }
        }
        return low;
    }

    // Crowded Adaptive mode: reserve the square width of all icon buttons and
    // let the active window's title use the remaining space (eliding if needed).
    readonly property real activeTitleCap: {
        if (!tasks.adaptiveIconMode || vertical || !Plasmoid.configuration.fill || tasks.width <= 0) {
            return Infinity;
        }

        let reserved = 0;
        let activeContent = 0;
        let hasActiveTitle = false;
        for (let i = 0; i < children.length; ++i) {
            const item = children[i];
            if (!item) {
                continue;
            }
            if (item.specialLabelWidth) {
                hasActiveTitle = true;
                activeContent = Math.max(activeContent, item.contentWidth);
            } else if (item.uncappedWidth !== undefined) {
                reserved += item.uncappedWidth;
            }
        }
        if (!hasActiveTitle) {
            return Infinity;
        }

        const budget = tasks.width * Math.max(1, rows);
        if (reserved + activeContent <= budget) {
            return Infinity;
        }
        return Math.max(0, budget - reserved);
    }

    readonly property real minimumWidth: children
        .filter(item => item.visible && item.width > 0)
        .reduce((minimumWidth, item) => Math.min(minimumWidth, item.width), Infinity)

    readonly property int stripeCount: {
        if (Plasmoid.configuration.maxStripes === 1) {
            return 1;
        }

        // The maximum number of stripes allowed by the applet's size
        const stripeSizeLimit = vertical
            ? Math.floor(parent.width / children[0].implicitWidth)
            : Math.floor(parent.height / children[0].implicitHeight)
        const maxStripes = Math.min(Plasmoid.configuration.maxStripes, stripeSizeLimit)

        if (Plasmoid.configuration.forceStripes) {
            return maxStripes;
        }

        // The number of tasks that will fill a "stripe" before starting the next one
        const maxTasksPerStripe = vertical
            ? Math.ceil(parent.height / LayoutMetrics.preferredMinHeight())
            : Math.ceil(parent.width / LayoutMetrics.preferredMinWidth())

        return Math.min(Math.ceil(count / maxTasksPerStripe), maxStripes)
    }

    readonly property int orthogonalCount: {
        return Math.ceil(count / stripeCount);
    }

    rows: vertical ? orthogonalCount : stripeCount
    columns: vertical ? stripeCount : orthogonalCount
}
