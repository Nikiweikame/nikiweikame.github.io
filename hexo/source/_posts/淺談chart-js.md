---
title: 淺談chart.js
date: 2025-12-14 14:39:45
tags: [js, JavaScript, chartjs]
---

# 前言 - 我為什麼想介紹 chartjs

該說是心血來潮、還是謀劃許久，
一切都必須從我最近應徵投履歷遇到得事情
公司方開出的加分條件是希望應徵人員會[chartjs](https://www.chartjs.org/docs/latest/)

而在眾多 JavaScript 應用程式開發者圖表庫中，Chart.js 目前是最受歡迎的。

這就表示，如果將來碰到圖表庫，會有很高的機率接觸到 chartjs

# 安裝

可以使用 npm 或是 CDN([CDNJS](https://cdnjs.com/libraries/Chart.js)、[jsDelivr](https://www.jsdelivr.com/package/npm/chart.js?path=dist))

```bash
// npm
npm install chart.js
```

```html
// CDN 2025/12/14
<script
  src="https://cdnjs.cloudflare.com/ajax/libs/Chart.js/4.5.0/chart.min.js"
  integrity="sha512-n/G+dROKbKL3GVngGWmWfwK0yPctjZQM752diVYnXZtD/48agpUKLIn0xDQL9ydZ91x6BiOmTIFwWjjFi2kEFg=="
  crossorigin="anonymous"
  referrerpolicy="no-referrer"
></script>
// jsDelivr
<script src="https://cdn.jsdelivr.net/npm/chart.js@4.5.1/dist/chart.umd.min.js"></script>
```

# 實作

- chatjs 主要作用在 canvas(畫布) 這個 element 上，先是建立 canvas

```javascript
<div>
  <canvas id="myChart"></canvas>
</div>
```

- 用 chartjs 控制輸入的參數

```js
const ctx = document.getElementById("myChart").getContext("2d");

new Chart(ctx, {
  type: "bar",
  data: {
    labels: ["Red", "Blue", "Yellow", "Green", "Purple", "Orange"],
    datasets: [
      {
        label: "# of Votes",
        data: [12, 19, 3, 5, 2, 3],
        borderWidth: 1,
      },
    ],
  },
  options: {
    scales: {
      y: {
        beginAtZero: true,
      },
    },
  },
});
```

new Chart(element(目標元素),config(設定參數))

# config

主要參數有四個分別是 type、data、options、plugins

## type 圖表類型

- Bar Chart 長條圖
- Bubble Chart 氣泡圖
- Line Chart 折線圖

- Mixed Chart Types 混合圖表
  將上述圖表混合使用
- Doughnut and Pie Charts 甜甜圈與派圖表
- Polar Area Chart 極區圖
- Radar Chart 雷達圖
- Scatter Chart 點散圖

## data 資料結構

- labels x 軸標籤，用陣列表示

- datasets 用陣列表示多組資料，每個資料集(物件)可以有自己的 label、data、backgroundColor、borderColor、borderWidth 等屬性

```js
const cfg = {
  type: "bar",
  data: {
    labels: ["a", "b"],
    datasets: [
      {
        label: "資料集 A",
        data: [20, 10],
        backgroundColor: "rgba(54, 162, 235, 0.5)",
        borderColor: "rgb(54, 162, 235)",
        borderWidth: 1,
      },
      {
        label: "資料集 B",
        data: [15, 25],
        backgroundColor: "rgba(255, 99, 132, 0.5)",
        borderColor: "rgb(255, 99, 132)",
        borderWidth: 1,
      },
    ],
  },
};
```

## options 圖表選項設定

- responsive：是否自動依容器縮放

```js
options: {
  responsive: true;
}
```

true（預設）：圖表會隨外層容器大小改變
false：使用 canvas 固定尺寸

👉 幾乎所有 Web 專案都會開啟

- maintainAspectRatio：是否維持長寬比

```js
options: {
  maintainAspectRatio: false;
}
```

true（預設）：維持原始比例
false：撐滿容器高度（搭配 Bootstrap 很常用）

👉 RWD 版面常會關掉

- scales：座標軸設定

```js
options: {
  scales: {
    x: {
      title: {
        display: true,
        text: '分類'
      }
    },
    y: {
      beginAtZero: true,
      title: {
        display: true,
        text: '數值'
      },
      min: 0,
      max: 100
    }
  }
}
```

beginAtZero：Y 軸從 0 開始（長條圖常用）
title.text：軸線說明文字
min：Y 軸最小值
max：Y 軸最大值

- legend：圖例顯示與位置

```js
options: {
  plugins: {
    legend: {
      display: true,
      position: 'top'
    }
  }
}
```

- title：圖表標題/subtitle：圖表副標題

```js
options: {
  plugins: {
    title: {
      display: true,
      text: '圖表標題'
    },
    subtitle: {
      display: true,
      text: '圖表副標題'
    }
  }
}
```

- interaction：滑鼠互動方式

```js
options: {
  interaction: {
    mode: 'index',
    intersect: false
  }
}
```

mode: 'index'：同一 X 軸的資料一起顯示
intersect: false：不必精準指到資料點

## plugins 插件
