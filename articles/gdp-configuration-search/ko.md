---
layout: post
title: "완전 탐색 없이 더 나은 공정 설계 찾기"
description: "미분 정보가 필요 없는 최적화로 공정 모델과 시뮬레이터에서 장치 선택을 비교하는 방법"
author: "Albert Joon Lee, Woosik Kim, and David E. Bernal Neira"
image: assets/images/gdp-configuration-search/cover-ko.webp
social_image: /assets/images/gdp-configuration-search/cover-ko.png
social_image_alt: "SECQUOIA 표지: 세 가지 후보 공정 흐름도 가운데 평가할 중앙 설계가 금색으로 강조되어 있다."
methodology_image_alt: "구성을 제안한다. 선택한 설계를 평가한다. 다음 구성을 선택한다."
social_image_width: 1200
social_image_height: 630
date: 2026-11-07 08:00:00 -0500
permalink: /ko/gdp-configuration-search/
lang: ko
translation_key: gdp-configuration-search
nav-menu: false
show_tile: false
---

<link rel="stylesheet" href="{{ '/assets/css/ai-agents-research.css' | relative_url }}">
<script defer src="{{ '/assets/js/reference-previews.js' | relative_url }}"></script>

*미분 정보가 필요 없는 최적화로 공정 모델과 시뮬레이터에서 장치 선택을 비교하는 방법*

**Albert Joon Lee, Woosik Kim, David E. Bernal Neira** · 퍼듀대학교 · 2026년 11월

<p class="article-cover">
  <a href="{{ '/assets/images/gdp-configuration-search/cover-ko.png' | relative_url }}" aria-label="표지를 원본 크기로 보기" title="표지를 원본 크기로 보기">
    <img src="{{ '/assets/images/gdp-configuration-search/cover-ko.webp' | relative_url }}" alt="{{ page.social_image_alt | escape }}" width="1200" height="630" decoding="async">
  </a>
</p>

[접근 방법](#model-and-search) · [실험](#what-we-tested) · [실무적 시사점](#choosing-a-method) · [참고문헌](#references)

엔지니어는 공정을 최적화하기 전에 어떤 공정을 구축할지부터 결정해야 한다.
어떤 반응기를 포함할 것인가?
분리 단수는 몇 단으로 할 것인가?
원료는 어디로 투입할 것인가?
이러한 선택에 따라 공정을 설명하는 방정식, 가능한 운전 조건, 달성할 수 있는 공정 성능이 달라진다.

단 하나의 설계를 평가하는 데에도 별도의 최적화 문제를 풀어야 할 수 있다.
예를 들어 두 반응기 배치를 비교하려면 각 배치의 온도, 유량, 장치 크기를 최적화해야 할 수 있다.
공정을 시뮬레이터로 모델링하는 경우에는 설계 하나의 최적 운전 조건을 찾는 데에만 시뮬레이션을 여러 차례 실행해야 한다.
여기에 장치 종류와 수, 단수, 원료 투입이나 재순환 위치 같은 이산적 선택지가 조합되면 가능한 구성이 순식간에 수백, 수천 개로 불어나 이를 모두 평가하기에는 비용이 지나치게 커진다.

새 [arXiv 프리프린트(사전공개 논문)](https://arxiv.org/abs/2611.05508) *Generalized Disjunctive Programming with Derivative-Free Configuration Search* [[1]](#ref-lee2026gdp)에서는 더 적은 평가로 좋은 설계를 찾는 방법을 연구했다.
여러 시험 문제에서 평가한 탐색 방법들은 전체 구성 중 일부만 탐색하고도 지금까지 확인된 최선의 설계를 찾았다.
같은 접근법을 의약품 공정 시뮬레이터와 기존 최적화 정식화가 제대로 풀지 못한 촉매 증류 모델에도 적용할 수 있었다.

<h2 class="unnumbered" id="model-and-search">모델과 탐색</h2>

설계 선택은 일반화된 이접 계획법(generalized disjunctive programming, GDP)으로 기술한다.
GDP는 대안과 대안 사이의 논리적 관계를 기술하며, 장치를 선택하면 해당 장치의 방정식이 활성화되고 제외하면 선택한 설계에서 그 방정식이 제거된다.
규칙을 통해 어떤 선택에 다른 선택이 함께 필요한지, 어떤 조합이 허용되지 않는지를 표현할 수 있다.
엔지니어는 이 규칙을 사용하여 허용되는 장치 배치를 지정할 수 있다.

기존 방법들은 대안들을 혼합정수 비선형 계획법(MINLP) 문제로 결합하거나 모델을 더 작은 문제들로 분해하여 이러한 모델을 푼다.
다만 모든 대안을 설명하는 방정식을 직접 사용할 수 있어야 하는데, 시뮬레이터에서는 이러한 방정식에 접근할 수 없는 경우가 있다.
모든 방정식을 사용할 수 있더라도 통합된 정식화는 수치적으로 풀기 어려울 수 있다.

선행 연구 [[2]](#ref-linan2020optimal), [[3]](#ref-ovalle2025logic)에서 개발한 외부 정수 변수 표현 방식을 사용하여 설계 선택을 나타낸다.
하나의 구성은 정수 좌표계의 한 점에 해당한다.
그 점을 선택하면 장치 선택을 고정하고 나머지 운전 변수를 최적화한다.

탐색은 다음 세 단계로 진행된다.

<figure id="research-setup" class="research-setup">
  <a class="research-diagram" href="{{ '/assets/images/gdp-configuration-search/methodology-ko.png' | relative_url }}" aria-label="도식을 원본 크기로 보기" title="도식을 원본 크기로 보기">
    <img src="{{ '/assets/images/gdp-configuration-search/methodology-ko.webp' | relative_url }}" alt="{{ page.methodology_image_alt | escape }}" width="1200" height="630" loading="lazy" decoding="async">
  </a>
  <ol class="research-steps">
    <li>
      <span class="step-number" aria-hidden="true">01</span>
      <h3>구성을 제안한다.</h3>
      <p>모델을 통해 평가할 장치 구성을 선택한다.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">02</span>
      <h3>선택한 설계를 평가한다.</h3>
      <p>해당 구성을 최적화하거나 시뮬레이션하여 성능 평가 결과를 얻는다.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">03</span>
      <h3>다음 구성을 선택한다.</h3>
      <p>지금까지의 결과를 사용하여 다음에 평가할 설계를 선택한다.</p>
    </li>
  </ol>
  <figcaption><strong>그림 1.</strong> GDP는 대안과 대안 사이의 논리적 관계를 기술한다.
  탐색은 평가 결과를 활용하여 다음에 시도할 설계를 선택한다.</figcaption>
</figure>

외부 정수 변수를 통해 논리 모델과 탐색 전략을 분리하여 GDP를 미분 정보가 필요 없는 최적화(DFO) 방법들과 결합한 것이 이번 연구 [[1]](#ref-lee2026gdp)의 핵심 기여다.
GDP 모델은 대안과 논리적 관계 및 각 설계를 평가하는 방법을 기술하는 역할을 그대로 맡고, 바깥쪽 탐색에는 평가 결과만 필요하다.
따라서 정수 변수를 다룰 수 있고 미분 정보가 필요 없는 적절한 방법이라면 이러한 구성들을 탐색하는 데 사용할 수 있다.

일부 방법은 인접한 설계들을 살펴보며 성능이 개선되는 방향으로 탐색한다.
다른 방법들은 설계 선택과 성능 사이의 관계를 적은 계산 비용으로 근사하는 대리 모델을 구축한다.
알고리즘은 이 근사 모델을 사용하여 좋은 결과를 낸 설계 주변의 설계를 시험할지, 다른 영역의 설계를 시도할지 선택한다.
여기서 “미분 정보가 필요 없다”는 것은 바깥쪽의 구성 탐색을 가리키며, 각 구성의 운전 조건을 최적화할 때는 미분 정보를 사용할 수 있다.

<h2 class="unnumbered" id="what-we-tested">실험 대상</h2>

선행 연구 [[2]](#ref-linan2020optimal), [[3]](#ref-ovalle2025logic)에서 개발한 이산 국소 하강 알고리즘([D-SDA](https://github.com/SECQUOIA/dsda-gdp)), 직접 탐색법([NOMAD](https://github.com/bbopt/nomad)), 여러 대리 모델 기반 방법([RBFOpt](https://github.com/coin-or/rbfopt), [MISO](https://pypi.org/project/soogo/), [BAM](https://pypi.org/project/bam-solver/), [FMQA-SA](https://github.com/SECQUOIA/bbo_via_fmqa)), 균등 추출을 기존 GDP 방법([GDPopt](https://pyomo.readthedocs.io/en/6.10.0/explanation/solvers/gdpopt.html) 및 MINLP 재정식화) 및 전수 열거와 함께 비교했다.
실험에는 공정 모델 9개, 수학적 시험 함수 21개, 의약품 제조 시뮬레이션, 촉매 증류탑이 포함되었다.
아래 세 사례에서는 평가 비용이 높은 경우, 시뮬레이터가 모델을 제공하는 경우, 기존 해법으로 풀기 어려운 경우에 각 방법이 어떤 성능을 보이는지 비교한다.

<h2 class="unnumbered" id="reactor-network">반응기 네트워크에서 필요한 문제 풀이 횟수 줄이기</h2>

첫 번째 사례는 선행 연구 [[2]](#ref-linan2020optimal), [[3]](#ref-ovalle2025logic)에서도 다뤘던 연속교반탱크반응기(CSTR) 직렬 네트워크다.
설계할 때는 사용할 반응기 수와 유체의 유입 또는 재순환 위치 등을 결정한다.
이 시스템은 전체 반응기 부피를 최소화하려면 사용 가능한 모든 반응기를 직렬로 연결하고 재순환 유체를 흐름 방향의 첫 번째 반응기로 되돌려 플러그 흐름 반응기(PFR)에 가깝게 운전해야 한다는 정답을 반응공학 이론으로부터 미리 알고 있어 좋은 시험 문제가 된다.
연구에서 가장 큰 네트워크에는 허용되는 구성이 465개 있다.
이를 모두 평가하려면 연속 최적화 하위 문제를 465번 풀어야 한다.

대리 모델 기반 방법인 [MISO](https://pypi.org/project/soogo/)와 [RBFOpt](https://github.com/coin-or/rbfopt)는 각각 10회 실행 중 10회와 9회에서 기준 목적함수 값에 도달했으며, 하위 문제 풀이 횟수의 중앙값은 약 30회였다.
이는 전수 열거에 필요한 작업량의 약 6–7%에 해당한다.

각 방법이 어떤 설계를 평가했는지 살펴보면 이러한 차이가 나타난 이유를 알 수 있다.
규모가 큰 네트워크에서 국소 하강법([D-SDA](https://github.com/SECQUOIA/dsda-gdp))은 성능이 떨어지는 동일한 구성에서 반복적으로 탐색을 멈췄다.
인접한 구성으로 바꿔서는 성능이 개선되지 않았지만, 다른 영역에는 더 나은 설계가 존재했다.
가장 큰 네트워크에서 이 국소해의 성능은 기준 설계보다 약 13% 떨어졌다.
이 구성에서 탐색이 멈춘 뒤에는 허용된 평가 횟수를 늘려도 별다른 효과가 없었다.

[RBFOpt](https://github.com/coin-or/rbfopt)와 [MISO](https://pypi.org/project/soogo/)는 현재까지 찾은 최선의 설계에서 멀리 떨어진 구성을 제안할 수 있었다.
따라서 국소 하강법이 개선되는 방향으로만 연속해서 이동할 때는 도달할 수 없는 설계도 시험할 수 있었다.

<figure id="reactor-results" class="paper-results">
  <a href="{{ '/assets/images/gdp-configuration-search/cstr30-results-ko.png' | relative_url }}" aria-label="반응기 네트워크 결과를 원본 크기로 보기" title="반응기 네트워크 결과를 원본 크기로 보기">
    <img src="{{ '/assets/images/gdp-configuration-search/cstr30-results-ko.webp' | relative_url }}" alt="CSTR30의 총 NLP 풀이 횟수를 로그 척도로 비교한 그림. RBFOpt는 10회 실행 중 9회, MISO는 10회 모두에서 기준값에 도달했으며, 풀이 횟수의 중앙값은 약 30회로 전수 열거에 필요한 465회보다 적다." width="1600" height="1216" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>그림 2.</strong> 가장 큰 반응기 네트워크(CSTR30)의 결과로, 논문의 그림을 수정한 것이다.
  각 표식은 한 번의 실행이 끝날 때까지 비선형 계획법(NLP) 하위 문제를 푼 총횟수를 나타낸다.
  RBFOpt와 MISO는 각각 10회 실행 중 9회와 10회에서 기준값에 도달했고 풀이 횟수의 중앙값은 각각 31.5회와 29.5회였으며, 허용되는 모든 구성을 평가하려면 NLP 하위 문제 풀이가 465회 필요하다.
  위쪽 7개 행은 각각 10회 실행한 결과이고, 아래쪽 GDPopt 3개 행은 각각 1회 실행한 결과다.
  회색 막대는 중앙 50% 구간을 나타내고, 검은 눈금은 중앙값을 나타낸다.
  검토할 후보 수의 한도는 43개이며, 기각된 구성은 NLP 문제를 풀 필요가 없다.
  <a href="{{ '/assets/images/gdp-configuration-search/cstr30-results-ko.png' | relative_url }}">원본 크기 그래프</a> · <a href="{{ '/assets/pdf/gdp-configuration-search/process-nlp-solves.pdf' | relative_url }}">원본 그림 전체(PDF)</a>.</figcaption>
</figure>

<h2 class="unnumbered" id="process-simulator">공정 시뮬레이터 활용하기</h2>

두 번째 사례는 항암제 로무스틴의 제조 공정이다.
이 공정을 다룬 선행 연구 [[4]](#ref-park2026ising)에서는 이산 설계 문제를 풀기 위해 이징(Ising) 기반 해법과 양자 어닐링(quantum annealing)까지 적용한 바 있다.
반응기와 결정화기를 조합하면 총 36가지 공정 구성을 만들 수 있다.
각 구성의 거동은 [PharmaPy](https://pharmapy.readthedocs.io/en/latest/) 공정 시뮬레이터로 평가한다.

이 문제에서는 시뮬레이터가 설계의 운전 결과를 제공하지만, 기존의 대수적 GDP 해법에 필요한 명시적 방정식은 사용할 수 없다.
장치를 선택하고 시뮬레이션으로 운전 조건을 최적화한 뒤 성능 평가 결과를 얻으면 되므로, 구성 탐색은 여전히 가능하다.

구성 평가 횟수를 최대 20회로 제한했을 때, [RBFOpt](https://github.com/coin-or/rbfopt)와 [MISO](https://pypi.org/project/soogo/)는 각각 10회 실행 모두에서 지금까지 확인된 최선의 구성을 찾아냈다.
각 구성의 운전 최적화에는 수 분이 걸렸으므로, 다음 설계를 선택하는 비용은 그 설계를 평가하는 비용에 비해 작았다.

엔지니어는 시뮬레이터의 방정식을 대수적 GDP 정식화로 옮기지 않고도 기존 공정 시뮬레이터를 사용하여 장치 대안을 비교할 수 있다.

<h2 class="unnumbered" id="catalytic-column">구성이 100,000개가 넘는 증류탑</h2>

세 번째 사례는 에틸 *tert*-부틸 에테르(ETBE)를 생산하기 위해 화학 반응과 분리를 결합한 촉매 증류탑이다.
이 시스템은 다비드 베르날 네이라(David E. Bernal Neira)의 안데스대학교(Universidad de los Andes) 석사 학위논문 [[5]](#ref-bernal2016etbe)과 당시 지도교수였던 호르헤 마리오 고메스(Jorge Mario Gómez)의 박사 학위논문에서 출발해, 이후 설계·제어 및 초구조 최적화 연구 [[6]](#ref-bernal2018simultaneous), [[7]](#ref-linan2020optimalII)에 이르기까지 꾸준히 다뤄 온 대상이다.
설계할 때는 원료 투입 위치, 촉매를 배치할 단, 증류탑 구조 등을 결정한다.
전체 GDP 모델에는 구성이 100,947개 있다.
이 중 허용되는 구성 54,159개로 탐색 영역을 제한했지만, 이 역시 모든 설계를 평가하기에는 부담스러운 규모였다.

평가 횟수를 최대 100회로 제한했을 때, [D-SDA](https://github.com/SECQUOIA/dsda-gdp)와 [MISO](https://pypi.org/project/soogo/)는 각각 10회 실행 중 3회에서 알려진 최선의 설계에 도달했다.
기준 설계에 도달한 경우는 드물었지만, 그에 근접한 결과를 얻은 실행은 많았다.
[D-SDA](https://github.com/SECQUOIA/dsda-gdp), [NOMAD](https://github.com/bbopt/nomad), [MISO](https://pypi.org/project/soogo/)의 결과 중앙값은 탐색 영역의 약 0.2%를 평가한 후 알려진 최선의 목적함수 값과 0.14% 이내의 차이를 보였다.

이 사례에서는 인접한 구성으로 바꾸면서 좋은 설계에 도달하는 경우가 많았기 때문에 국소 하강법도 경쟁력 있는 성능을 보였다.
반면 반응기 네트워크에서는 성능이 떨어지는 설계에 도달한 뒤 인접한 구성에서도 개선책을 찾지 못해 탐색이 반복적으로 멈췄다.

기존 혼합정수 비선형 정식화는 더 심각한 어려움을 겪었다.
공개된 초기점에서 출발했을 때, 논문에 보고된 실험 조건에서는 시험한 해법 중 어느 것도 기준값과의 차이가 15% 이내인 설계를 찾지 못했다.
추가 검증에서는 실제로 가능한 설계가 있는데도 실현 불가능하다고 판정하거나, 더 나은 해가 있는데도 전역 최적성을 인증하는 결과가 나왔다.

이는 설치 가능한 모든 단과 촉매 위치에 대한 방정식을 하나의 정식화에 포함하면서 생기는 수치적 부담 때문일 수 있다.
존재하지 않는 장치에 해당하는 방정식도 해법의 완화 문제에서 어려움을 일으킬 수 있다.
고정된 구성을 평가하면 그 설계에 속하는 방정식만 풀 수 있다.
이 실험에서는 통합된 정식화가 신뢰할 만한 결과를 내지 못한 경우에도 개별 설계는 성공적으로 평가할 수 있었다.

<h2 class="unnumbered" id="choosing-a-method">탐색 방법 선택하기</h2>

평가 비용에 따라 적합한 탐색 방법이 달라진다.
대리 모델을 구축하고 갱신하는 데는 시간이 든다.
구성을 거의 즉시 평가할 수 있다면 이러한 추가 비용이 평가 횟수를 줄여 얻는 이익보다 클 수 있다.
연구에 사용한 소규모 대수 모델에서는 전수 열거나 기존 재정식화가 더 간단하고 빠른 선택인 경우가 많았다.
각 평가에 수 분이 걸린다면 다음 설계를 선택하는 데 추가로 쓰는 시간은 평가를 줄여 절약하는 시간에 비해 작을 수 있다.

장치 선택에 번호를 부여하는 방식도 탐색에 영향을 준다.
정수 좌표를 어떻게 부여하느냐에 따라 어떤 구성들이 서로 가까운 것으로 취급되는지가 달라진다.
단수처럼 자연스러운 순서가 있는 의사결정에서는 인접한 좌표가 물리적으로 유사한 설계에 대응하며, 이러한 순서 구조를 활용하는 것이 선행 연구 [[3]](#ref-ovalle2025logic)에서 제안한 외부 변수 재정식화의 핵심 아이디어였다.
반응기 종류와 같은 범주에서는 부여한 순서가 임의적일 수 있다.
로무스틴 실험에서는 이러한 대안의 순서를 바꾸자 여러 방법의 탐색 양상이 달라졌다.
따라서 탐색 방법을 비교할 때는 범주형 선택의 순서도 확인해야 한다.

기준 목적함수 값에 도달한 실행 횟수는 성능 지표 중 하나일 뿐이다.
엄격한 목표에는 미치지 못하더라도 공학적 검토에 필요한 수준으로 목표에 근접한 설계를 꾸준히 찾는 방법이 있을 수 있다.
방법을 비교할 때는 최종 설계의 품질과 변동성, 평가 횟수, 총 계산 비용을 함께 살펴봐야 한다.

<h2 class="unnumbered" id="limits">비교의 한계</h2>

대부분의 벤치마크에서는 저장된 구성별 평가 결과를 사용하여 탐색 전략을 비교했으며, 촉매 증류탑 사례에서는 탐색 중 새로 요청된 구성을 평가했다.
각 구성에 대한 연속 최적화는 국소해에 머물 수 있다.
비교 실험의 반복 실행 횟수는 제한적이었으며, 촉매 증류탑의 기준 설계는 신뢰할 만한 전역 최적성 증명 없이 지금까지 찾은 최선의 설계이다.

<h2 class="unnumbered" id="next-steps">다음으로 시도할 것</h2>

이 실험 결과는 공정 모델에 맞는 탐색 방법을 선택하는 데 도움이 된다.
구성 수가 적고 평가 비용이 낮다면 전수 열거나 기존 재정식화부터 시도한다.
인접한 구성으로 바꾸면서 좋은 설계에 도달할 수 있다면 국소 하강법이 효과적일 수 있다.
각 평가의 비용이 높고 국소 하강법이 성능이 떨어지는 설계에서 반복적으로 멈춘다면 더 멀리 떨어진 구성도 시험할 수 있는 대리 모델 기반 방법을 고려한다.

시뮬레이터는 모든 방정식을 공개하지 않고도 평가 결과를 제공할 수 있다.
통합된 정식화를 풀기 어렵더라도 선택한 구성들을 별도로 평가하면 유용한 설계를 얻을 수 있다.
어느 경우든 찾아낸 설계의 품질과 그 설계를 찾는 데 든 총시간을 비교한다.

<h2 class="unnumbered" id="aiche-presentations">관련 AIChE 발표</h2>

AIChE 연례 학술대회 프로그램에는 Albert Lee의 GDP와 미분 정보가 필요 없는 최적화에 관한 기존 발표와 관련 발표 두 건이 수록되어 있다.

- [Integration of Derivative Free Optimization with Logic-Based Solutions of Generalized Disjunctive Programming](https://proceedings.aiche.org/conferences/aiche-annual-meeting/2025/proceeding/paper/integration-derivative-free) — 2025년 연례 학술대회, 발표 531b.
- [Discrete Nonlinear Algorithms for Process Design and Operations](https://studio.m-anage.com/aiche/2026/meetingapp.cgi/Paper/738217) — 2026년 연례 학술대회, 발표 484a.
- [Generalized Disjunctive Programming Via Factorization Machines and Quantum Annealers](https://studio.m-anage.com/aiche/2026/meetingapp.cgi/Paper/738252) — 2026년 연례 학술대회, 발표 608g.

<h2 class="unnumbered" id="references">참고문헌</h2>

<div id="refs" lang="en" class="references csl-bib-body" data-entry-spacing="0" role="list">
<div id="ref-lee2026gdp" class="csl-entry" role="listitem">
<div class="csl-left-margin">[1] </div><div class="csl-right-inline">A. J. Lee, W. Kim, and D. E. Bernal Neira, <span>“Generalized Disjunctive Programming with Derivative-Free Configuration Search,”</span> arXiv preprint <a href="https://arxiv.org/abs/2611.05508">arXiv:2611.05508</a>, 2026.</div>
</div>
<div id="ref-linan2020optimal" class="csl-entry" role="listitem">
<div class="csl-left-margin">[2] </div><div class="csl-right-inline">D. A. Liñán, D. E. Bernal, L. A. Ricardez-Sandoval, and J. M. Gómez, <span>“Optimal design of superstructures for placing units and streams with multiple and ordered available locations. Part I: A new mathematical framework,”</span> <em>Computers &amp; Chemical Engineering</em>, vol. 137, p. 106794, 2020, doi: <a href="https://doi.org/10.1016/j.compchemeng.2020.106794">10.1016/j.compchemeng.2020.106794</a>.</div>
</div>
<div id="ref-ovalle2025logic" class="csl-entry" role="listitem">
<div class="csl-left-margin">[3] </div><div class="csl-right-inline">D. Ovalle, D. A. Liñán, A. Lee, J. M. Gómez, L. Ricardez-Sandoval, I. E. Grossmann, and D. E. Bernal Neira, <span>“Logic-Based Discrete-Steepest Descent: A solution method for process synthesis Generalized Disjunctive Programs,”</span> <em>Computers &amp; Chemical Engineering</em>, vol. 195, p. 108993, 2025, doi: <a href="https://doi.org/10.1016/j.compchemeng.2024.108993">10.1016/j.compchemeng.2024.108993</a>.</div>
</div>
<div id="ref-park2026ising" class="csl-entry" role="listitem">
<div class="csl-left-margin">[4] </div><div class="csl-right-inline">Y. Park and D. E. Bernal Neira, <span>“A computational study of Ising-based solvers for discrete landscape exploration in process optimization,”</span> <em>AIChE Journal</em>, p. e70656, 2026, doi: <a href="https://doi.org/10.1002/aic.70656">10.1002/aic.70656</a>.</div>
</div>
<div id="ref-bernal2016etbe" class="csl-entry" role="listitem">
<div class="csl-left-margin">[5] </div><div class="csl-right-inline">D. E. Bernal Neira, <em>Optimal design and control of a catalytic distillation column—case study: Ethyl tert-butyl ether (ETBE) synthesis column</em>, MSc thesis, Universidad de los Andes, 2016.</div>
</div>
<div id="ref-bernal2018simultaneous" class="csl-entry" role="listitem">
<div class="csl-left-margin">[6] </div><div class="csl-right-inline">D. E. Bernal, C. Carrillo-Diaz, J. M. Gómez, and L. A. Ricardez-Sandoval, <span>“Simultaneous design and control of catalytic distillation columns using comprehensive rigorous dynamic models,”</span> <em>Industrial &amp; Engineering Chemistry Research</em>, vol. 57, no. 7, pp. 2587–2608, 2018, doi: <a href="https://doi.org/10.1021/acs.iecr.7b04205">10.1021/acs.iecr.7b04205</a>.</div>
</div>
<div id="ref-linan2020optimalII" class="csl-entry" role="listitem">
<div class="csl-left-margin">[7] </div><div class="csl-right-inline">D. A. Liñán, D. E. Bernal, L. A. Ricardez-Sandoval, and J. M. Gómez, <span>“Optimal design of superstructures for placing units and streams with multiple and ordered available locations. Part II: Rigorous design of catalytic distillation columns,”</span> <em>Computers &amp; Chemical Engineering</em>, vol. 139, p. 106845, 2020, doi: <a href="https://doi.org/10.1016/j.compchemeng.2020.106845">10.1016/j.compchemeng.2020.106845</a>.</div>
</div>
</div>
